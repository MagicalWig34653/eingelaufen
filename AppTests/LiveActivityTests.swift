import Foundation
import GearCore
import Testing
@testable import Eingelaufen

/// M7: Live Activity in der App (SPEC 7.3, 14.2; PLATTFORM F-07…F-09). Koordinator gegen eine aufzeichnende Hülle statt
/// ActivityKit; Tasten laufen über denselben Befehl wie der Posteingang (`resolvePending`, ein Commit), danach
/// Update oder Ende (A-04: Seiteneffekte nach dem Commit).
private let cycling = SportCategory.cycling.defaultSportType

actor RecordingLiveActivityClient: LiveActivityClient {
    var isEnabled: Bool
    var failStart = false
    private(set) var current: LiveActivityContent?
    private(set) var starts: [LiveActivityContent] = []
    private(set) var updates: [LiveActivityContent] = []
    private(set) var ends = 0
    /// Beendete Karte, die noch auf dem Sperrbildschirm liegt (nach Ablauf bis zu 4 h, F-09).
    private(set) var lingering = false

    init(enabled: Bool = true) { isEnabled = enabled }

    func setEnabled(_ value: Bool) { isEnabled = value }
    func setFailStart() { failStart = true }
    /// Das System beendet die Aktivität (Ablauf nach 8 h oder Wegwischen durch den Nutzer).
    func expire() {
        current = nil
        lingering = true
    }

    func enabled() async -> Bool { isEnabled }
    func running() async -> LiveActivityContent? { current }
    func start(_ content: LiveActivityContent) async throws {
        if failStart { throw LiveActivityClientError.startFailed }
        starts.append(content)
        current = content
    }
    func update(_ content: LiveActivityContent) async {
        updates.append(content)
        current = content
    }
    func end() async {
        ends += 1
        current = nil
        lingering = false
    }
}

private struct World {
    let p: PersistenceActor
    let client: RecordingLiveActivityClient
    let memory: MemoryShownStore
    let coordinator: LiveActivityCoordinator
    let bikeA: GearItem, bikeB: GearItem
    let ride: ActivityRecord
    let pendingID: UUID
}

/// Zwei Räder, eine Fahrt mit offenem Vorschlag „Rad A“ (Revision 1), Alternative „Rad B“.
private func world(enabled: Bool = true, pendings: Int = 1) async throws -> World {
    let p = try makePersistence()
    let bikeA = GearItem(name: "Rad A", createdAt: day(-100), category: .cycling, subtype: .roadBike)
    let bikeB = GearItem(name: "Rad B", createdAt: day(-99), category: .cycling, subtype: .roadBike)
    var d = GearDataset()
    d.gear = [bikeA, bikeB]
    d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: day(-100)) }
    for n in 0..<pendings {
        let ride = ActivityRecord(source: .healthKit, sourceID: "W\(n)", sportType: cycling, startAt: day(Double(1 + n)),
                                  endAt: day(Double(1 + n)).addingTimeInterval(3_600), distanceMeters: 30_000, durationSeconds: 3_600)
        d.activities.append(ride)
        d.pendings.append(PendingAssignment(activityID: ride.id, state: .suggested, proposedGearIDs: [bikeA.id],
                                            alternatives: [[bikeB.id]], reason: .history, confidence: .medium, createdAt: day(1)))
    }
    try await p.load(d)
    let client = RecordingLiveActivityClient(enabled: enabled)
    let memory = MemoryShownStore()
    // Jüngste Fahrt zuerst: auf sie beziehen sich die Tasten.
    let newest = d.pendings.last!
    let ride = d.activities.last!
    return World(p: p, client: client, memory: memory,
                 coordinator: LiveActivityCoordinator(persistence: p, client: client, memory: memory),
                 bikeA: bikeA, bikeB: bikeB, ride: ride, pendingID: newest.id)
}

@Suite struct LiveActivityTests {

    // MARK: Start nur im erlaubten Kontext (F-07)

    @Test func foregroundStartShowsTheOpenEntryWithBothButtons() async throws {
        let w = try await world()
        #expect(await w.coordinator.refresh(mayStart: true) == .start(try #require(await w.client.running())))
        let c = try #require(await w.client.starts.first)
        #expect(c.pendingID == w.pendingID && c.proposalRevision == 1 && c.openCount == 1)
        #expect(c.buttons.map(\.title) == ["Rad A", "Rad B"])
        #expect(c.distanceMeters == 30_000)
        #expect(w.memory.shown() == [w.pendingID])
    }

    @Test func backgroundCommitNeverStartsOne() async throws {
        let w = try await world()
        #expect(await w.coordinator.refresh(mayStart: false) == .none)
        #expect(await w.client.starts.isEmpty)
    }

    @Test func repeatedRefreshStartsOnlyOnce() async throws {
        let w = try await world()
        async let a = w.coordinator.refresh(mayStart: true)
        async let b = w.coordinator.refresh(mayStart: true)
        _ = await (a, b)
        #expect(await w.client.starts.count == 1)
        #expect(await w.client.updates.isEmpty, "gleicher Zustand wird nicht erneut gesendet")
    }

    // MARK: Tasten (LiveActivityIntent) und Auflösung

    @Test func confirmTapBooksOnceAndEndsTheActivity() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        let tap = LiveActivityTap(pendingID: w.pendingID, proposalRevision: 1, kind: .confirm, gearIDs: [w.bikeA.id])
        await w.coordinator.handle(tap, now: day(2))
        #expect(try await w.p.dataset().assignments.map(\.gearID) == [w.bikeA.id])
        #expect(await w.client.ends == 1)
        #expect(await w.client.running() == nil)
        // Wiederholter Tap (zweiter Intent-Aufruf, alte Ansicht): keine zweite Buchung.
        await w.coordinator.handle(tap, now: day(3))
        #expect(try await w.p.dataset().assignments.count == 1)
    }

    @Test func chooseTapBooksTheAlternative() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        await w.coordinator.handle(LiveActivityTap(pendingID: w.pendingID, proposalRevision: 1, kind: .choose, gearIDs: [w.bikeB.id]),
                                   now: day(2))
        #expect(try await w.p.dataset().assignments.map(\.gearID) == [w.bikeB.id])
        #expect(try await w.p.dataset().pendings.first?.state == .resolved)
    }

    @Test func staleTapBooksNothingAndKeepsTheActivity() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        await w.coordinator.handle(LiveActivityTap(pendingID: w.pendingID, proposalRevision: 7, kind: .confirm, gearIDs: [w.bikeA.id]),
                                   now: day(2))
        #expect(try await w.p.dataset().assignments.isEmpty)
        #expect(await w.client.running()?.pendingID == w.pendingID, "offene Zuordnung bleibt sichtbar")
    }

    @Test func tapForAnUnknownEntryChangesNothing() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        await w.coordinator.handle(LiveActivityTap(pendingID: UUID(), proposalRevision: 1, kind: .confirm, gearIDs: [w.bikeA.id]),
                                   now: day(2))
        #expect(try await w.p.dataset().assignments.isEmpty)
        #expect(await w.client.running() != nil)
    }

    @Test func resolvingOneOfTwoUpdatesToTheNextEntryFromTheBackground() async throws {
        let w = try await world(pendings: 2)
        await w.coordinator.refresh(mayStart: true)
        #expect(await w.client.running()?.openCount == 2)
        // Wie ein Commit aus dem Posteingang, einer Mitteilungsaktion oder dem Import-Weckruf.
        _ = try await w.p.apply(.resolvePending(id: w.pendingID, action: .confirm(proposalRevision: 1), remember: false), now: day(5))
        #expect(await w.coordinator.refresh(mayStart: false) != .none)
        let next = try #require(await w.client.running())
        #expect(next.openCount == 1 && next.pendingID != w.pendingID)
        #expect(await w.client.starts.count == 1, "Update, kein zweiter Start")
    }

    // MARK: Ablauf, Fehler, Fallback (SPEC 7.3, 14.2)

    @Test func expiredActivityLeavesTheInboxAndDoesNotReturnForTheSameEntry() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        await w.client.expire()
        #expect(await w.coordinator.refresh(mayStart: true) == .none)
        #expect(try await w.p.dataset().pendings.first?.state == .suggested, "Posteingang unberührt")
        // Ausdrücklicher Start (Kurzbefehl/Steuerelement) zeigt sie wieder.
        #expect(await w.coordinator.refresh(mayStart: true, explicit: true) != .none)
        #expect(await w.client.starts.count == 2)
    }

    @Test func expiredCardIsRemovedOnceNothingIsOpen() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        await w.client.expire()
        await w.coordinator.refresh(mayStart: false)
        #expect(await w.client.lingering, "solange etwas offen ist, bleibt die abgelaufene Karte")
        _ = try await w.p.apply(.resolvePending(id: w.pendingID, action: .confirm(proposalRevision: 1), remember: false), now: day(2))
        await w.coordinator.refresh(mayStart: false)
        #expect(await !w.client.lingering, "nichts mehr offen: keine Karte mit wirkungslosen Tasten")
    }

    @Test func failedStartKeepsEverythingInTheInboxAndRetriesLater() async throws {
        let w = try await world()
        await w.client.setFailStart()
        _ = await w.coordinator.refresh(mayStart: true)
        #expect(await w.client.running() == nil)
        #expect(w.memory.shown().isEmpty, "nicht als gezeigt merken")
        #expect(try await w.p.dataset().pendings.first?.state == .suggested)
    }

    @Test func disabledLiveActivitiesFallBackToTheInbox() async throws {
        let w = try await world(enabled: false)
        #expect(await w.coordinator.refresh(mayStart: true) == .none)
        #expect(await w.client.starts.isEmpty)
        // Der Posteingang funktioniert unverändert.
        _ = try await w.p.apply(.resolvePending(id: w.pendingID, action: .confirm(proposalRevision: 1), remember: false), now: day(2))
        #expect(try await w.p.dataset().assignments.count == 1)
    }

    @Test func switchingOffWhileRunningEndsIt() async throws {
        let w = try await world()
        await w.coordinator.refresh(mayStart: true)
        await w.client.setEnabled(false)
        #expect(await w.coordinator.refresh(mayStart: false) == .end)
        #expect(await w.client.running() == nil)
    }

    @Test func intentParametersRoundTrip() throws {
        let tap = LiveActivityTap(pendingID: UUID(), proposalRevision: 4, kind: .choose, gearIDs: [UUID(), UUID()])
        let intent = ResolveAssignmentIntent(tap)
        #expect(intent.tap == tap)
        var broken = intent
        broken.gearIDs = "kaputt"
        #expect(broken.tap == nil, "unlesbare Parameter werden nie geraten")
    }
}
