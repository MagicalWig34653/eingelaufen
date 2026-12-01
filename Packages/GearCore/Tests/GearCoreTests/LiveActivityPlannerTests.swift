import Testing
import Foundation
@testable import GearCore

// M7: Live Activity „Offene Zuordnungen“ (SPEC 7.3, 14.2; ARCHITEKTUR 6.2; PLATTFORM F-07…F-09).

private let bikeA = id(3), bikeB = id(4), bikeC = id(5)

private func dataset(_ pendings: [PendingAssignment], activities: [ActivityRecord]? = nil,
                     gear: [GearItem] = [GearItem(id: bikeA, name: "Canyon Endurace"), GearItem(id: bikeB, name: "Cube Agree"),
                                         GearItem(id: bikeC, name: "Rose Backroad")]) -> GearDataset {
    var d = GearDataset()
    d.gear = gear
    d.pendings = pendings
    d.activities = activities ?? pendings.enumerated().map { i, p in
        ActivityRecord(id: p.activityID, sportType: cycling, startAt: day(10 + i), endAt: day(10 + i, hour: 2),
                       distanceMeters: 42_000, durationSeconds: 7_200)
    }
    return d
}

private func suggested(_ n: Int, revision: Int = 2, state: PendingState = .suggested) -> PendingAssignment {
    PendingAssignment(id: id(500 + n), activityID: id(1_000 + n), state: state, proposedGearIDs: [bikeA],
                      alternatives: [[bikeB], [bikeC]], reason: .history, confidence: .medium, proposalRevision: revision)
}

private func ambiguous(_ n: Int, candidates: [UUID] = [bikeA, bikeB, bikeC]) -> PendingAssignment {
    PendingAssignment(id: id(500 + n), activityID: id(1_000 + n), state: .unresolved, candidateGearIDs: candidates,
                      reason: .multipleCandidates)
}

private func content(_ d: GearDataset) -> LiveActivityContent? { LiveActivityPlanner.content(in: d) }

@Suite("LiveActivityPlanner (Spec 7.3, 14.2)")
struct LiveActivityPlannerTests {

    // MARK: Inhalt

    @Test func emptyInboxShowsNothing() {
        #expect(content(dataset([])) == nil)
    }

    @Test func entriesWithoutAnythingToConfirmOrChooseShowNothing() {
        let bare = PendingAssignment(id: id(501), activityID: id(1_001), state: .unresolved)
        #expect(content(dataset([bare])) == nil)
    }

    @Test func showsNewestOpenActivityWithCountSportDurationAndDistance() throws {
        // Aktivität 2 ist die jüngste (Tag 11).
        let c = try #require(content(dataset([suggested(1), suggested(2, revision: 5)])))
        #expect(c.openCount == 2)
        #expect(c.pendingID == id(502))
        #expect(c.proposalRevision == 5)
        #expect(c.sport == .cycling)
        #expect(c.startAt == day(11))
        #expect(c.durationSeconds == 7_200)
        #expect(c.distanceMeters == 42_000)
    }

    @Test func missingDistanceStaysNilNeverZero() throws {
        let p = suggested(1)
        let a = ActivityRecord(id: p.activityID, sportType: run, startAt: day(3), endAt: day(3, hour: 1),
                               distanceMeters: nil, durationSeconds: 3_600)
        let c = try #require(content(dataset([p], activities: [a])))
        #expect(c.distanceMeters == nil)
        #expect(c.sport == .running)
    }

    @Test func proposalGivesConfirmFirstThenTheFirstAlternativeAtMostTwoButtons() throws {
        let c = try #require(content(dataset([suggested(1)])))
        #expect(c.buttons == [LiveActivityButton(kind: .confirm, gearIDs: [bikeA], title: "Canyon Endurace"),
                              LiveActivityButton(kind: .choose, gearIDs: [bikeB], title: "Cube Agree")])
        #expect(c.hasMore)
    }

    @Test func ignoredProposalStillOffersConfirm() throws {
        let c = try #require(content(dataset([suggested(1, state: .ignored)])))
        #expect(c.buttons.first?.kind == .confirm)
    }

    @Test func ambiguousEntryOffersTheFirstTwoCandidatesAsChoicesNeverAForcedProposal() throws {
        let c = try #require(content(dataset([ambiguous(1)])))
        #expect(c.buttons.map(\.kind) == [.choose, .choose])
        #expect(c.buttons.map(\.gearIDs) == [[bikeA], [bikeB]])
        #expect(c.hasMore, "dritter Kandidat nur über „Weitere“")
    }

    @Test func singleCandidateHasNoMoreButStillMoreWhenOtherEntriesAreOpen() throws {
        let one = try #require(content(dataset([ambiguous(1, candidates: [bikeA])])))
        #expect(one.buttons.count == 1)
        #expect(!one.hasMore)
        let two = try #require(content(dataset([ambiguous(1, candidates: [bikeA]), ambiguous(2, candidates: [bikeB])])))
        #expect(two.hasMore, "weitere offene Zuordnung im Posteingang")
    }

    @Test func deletedGearIsNeverOfferedAsButton() throws {
        let c = try #require(content(dataset([ambiguous(1)], gear: [GearItem(id: bikeB, name: "Cube Agree")])))
        #expect(c.buttons.map(\.gearIDs) == [[bikeB]])
    }

    @Test func proposalWithSeveralItemsJoinsTheNames() throws {
        var p = suggested(1)
        p.proposedGearIDs = [bikeA, bikeC]
        let c = try #require(content(dataset([p])))
        #expect(c.buttons.first == LiveActivityButton(kind: .confirm, gearIDs: [bikeA, bikeC], title: "Canyon Endurace, Rose Backroad"))
    }

    @Test func longNamesAreShortenedAndTheStateStaysFarBelowFourKilobytes() throws {
        let long = String(repeating: "Sehr langer Fahrradname ", count: 40)
        let gear = [GearItem(id: bikeA, name: long), GearItem(id: bikeB, name: long), GearItem(id: bikeC, name: long)]
        var p = suggested(1)
        p.proposedGearIDs = [bikeA, bikeB, bikeC]
        let c = try #require(content(dataset([p], gear: gear)))
        #expect(c.buttons.allSatisfy { $0.title.count <= LiveActivityPlanner.maxTitleLength })
        #expect(c.buttons[0].title.hasSuffix("…"))
        // PLATTFORM F-09: statische und dynamische Daten zusammen höchstens 4 KB.
        #expect(try JSONEncoder().encode(c).count < 4_096 / 2)
    }

    @Test func finalAndDeletedEntriesDoNotCount() throws {
        var done = suggested(1)
        done.state = .resolved
        let gone = suggested(2)
        var d = dataset([done, gone, suggested(3)])
        d.activities[1].deletedAt = day(20)
        let c = try #require(content(d))
        #expect(c.openCount == 1)
        #expect(c.pendingID == id(503))
    }

    // MARK: Start, Update, Ende (F-07)

    @Test func startsOnlyWhereStartingIsAllowedAndActivitiesAreEnabled() throws {
        let c = try #require(content(dataset([suggested(1)])))
        #expect(LiveActivityPlanner.step(desired: c, running: nil, enabled: true, mayStart: true, shown: []) == .start(c))
        // Hintergrund (HealthKit-Weckruf, Mitteilungsaktion): kein Start ohne APNs (F-07).
        #expect(LiveActivityPlanner.step(desired: c, running: nil, enabled: true, mayStart: false, shown: []) == .none)
        // Vom Nutzer abgeschaltet: Fallback, nichts tun (SPEC 7.3).
        #expect(LiveActivityPlanner.step(desired: c, running: nil, enabled: false, mayStart: true, shown: []) == .none)
    }

    @Test func runningActivityIsUpdatedFromTheBackgroundAndUnchangedStateIsNotResent() throws {
        let old = try #require(content(dataset([suggested(1), suggested(2)])))
        let new = try #require(content(dataset([suggested(1)])))
        #expect(LiveActivityPlanner.step(desired: new, running: old, enabled: true, mayStart: false, shown: []) == .update(new))
        #expect(LiveActivityPlanner.step(desired: new, running: new, enabled: true, mayStart: false, shown: []) == .none)
    }

    @Test func emptyInboxEndsTheActivityEvenInTheBackgroundOrWhenDisabled() throws {
        let old = try #require(content(dataset([suggested(1)])))
        #expect(LiveActivityPlanner.step(desired: nil, running: old, enabled: true, mayStart: false, shown: []) == .end)
        #expect(LiveActivityPlanner.step(desired: nil, running: old, enabled: false, mayStart: false, shown: []) == .end)
        #expect(LiveActivityPlanner.step(desired: nil, running: nil, enabled: true, mayStart: true, shown: []) == .none)
    }

    @Test func disabledWhileRunningEndsTheActivity() throws {
        let c = try #require(content(dataset([suggested(1)])))
        #expect(LiveActivityPlanner.step(desired: c, running: c, enabled: false, mayStart: true, shown: []) == .end)
    }

    @Test func expiredOrDismissedActivityIsNotRestartedForTheSameEntry() throws {
        // SPEC 7.3: kein dauerhafter Mehrtages-Posteingang. Nach Ablauf (8 h) oder Wegwischen startet sie erst für eine
        // neue offene Zuordnung wieder; der Posteingang bleibt unberührt.
        let c = try #require(content(dataset([suggested(1)])))
        #expect(LiveActivityPlanner.step(desired: c, running: nil, enabled: true, mayStart: true, shown: [id(501)]) == .none)
        let newer = try #require(content(dataset([suggested(1), suggested(2)])))
        #expect(LiveActivityPlanner.step(desired: newer, running: nil, enabled: true, mayStart: true, shown: [id(501)]) == .start(newer))
    }

    @Test func intentStartIgnoresTheShownMemory() throws {
        // Ausdrücklicher Start durch den Nutzer (Kurzbefehl/Steuerelement, LiveActivityIntent) zeigt sie wieder.
        let c = try #require(content(dataset([suggested(1)])))
        #expect(LiveActivityPlanner.step(desired: c, running: nil, enabled: true, mayStart: true, shown: [id(501)],
                                         explicit: true) == .start(c))
    }

    @Test func shownMemoryKeepsOnlyOpenEntriesAndAddsTheShownOne() throws {
        let d = dataset([suggested(1), suggested(2)])
        let c = try #require(content(d))
        let shown = LiveActivityPlanner.remember(shown: [id(501), id(999)], showing: c, in: d)
        #expect(shown == [id(501), id(502)])
        #expect(LiveActivityPlanner.remember(shown: [id(501)], showing: nil, in: dataset([])) == [])
    }

    // MARK: Tasten (LiveActivityIntent)

    @Test func confirmButtonCarriesTheRevisionSoAStaleTapBooksNothing() {
        let button = LiveActivityButton(kind: .confirm, gearIDs: [bikeA], title: "Canyon Endurace")
        #expect(button.action(proposalRevision: 2) == .confirm(proposalRevision: 2))
        let stale = InboxReducer.reduce(suggested(1, revision: 3), button.action(proposalRevision: 2), now: day(20))
        #expect(stale.result == .noOp(.staleRevision))
        #expect(stale.assignments.isEmpty)
    }

    @Test func chooseButtonChoosesExactlyItsGearAndARepeatedTapIsANoOp() {
        let button = LiveActivityButton(kind: .choose, gearIDs: [bikeB], title: "Cube Agree")
        #expect(button.action(proposalRevision: 2) == .choose(gear: [bikeB]))
        let first = InboxReducer.reduce(ambiguous(1), button.action(proposalRevision: 1), now: day(20))
        #expect(first.result == .applied)
        let again = InboxReducer.reduce(first.pending, button.action(proposalRevision: 1), now: day(20))
        #expect(again.result == .noOp(.alreadyFinal(.resolved)))
        #expect(again.assignments.isEmpty)
    }

    @Test func gearListRoundTripsThroughTheIntentParameter() {
        let ids = [bikeA, bikeC]
        #expect(LiveActivityButton.gearIDs(from: LiveActivityButton.parameter(for: ids)) == ids)
        #expect(LiveActivityButton.gearIDs(from: "kaputt,\(bikeA.uuidString)") == nil, "Unlesbares nie raten")
        #expect(LiveActivityButton.gearIDs(from: "") == nil)
    }
}
