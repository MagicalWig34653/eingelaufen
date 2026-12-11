import Testing
import Foundation
@testable import GearCore

private let bike = id(1), shoes = id(2), chain = id(3)

private let gear = [
    GearItem(id: bike, name: "Rad", category: .cycling),
    GearItem(id: shoes, name: "Schuhe", category: .running),
    GearItem(id: chain, name: "Kette", category: .cycling),
]

private var utc: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}

private func event(_ n: Int, _ gear: UUID, _ kind: MaintenanceKind, at: Date) -> MaintenanceEvent {
    MaintenanceEvent(id: id(2_000 + n), gearID: gear, kind: kind, performedAt: at)
}

/// Rad mit montierter Kette: zwei Fahrten (eine ohne Distanz), ein Lauf, Kette geschmiert, Teil am Rad ersetzt.
private struct World {
    var activities = [
        activity(1, start: day(10), distance: 40_000),
        activity(2, start: day(20), hours: 2, distance: nil),
        activity(3, start: day(30), distance: 5_000, sport: run),
    ]
    var maintenance = [
        event(1, chain, .lubricated, at: day(15)),
        event(2, bike, .partReplaced, at: day(25)),
    ]
    var segments: [ActivitySegment] = []
    var installations = [mount(chain, in: bike, from: day(0))]
    var assignments: [ActivityGearAssignment] {
        [assign(activities[0], bike), assign(activities[1], bike), assign(activities[2], shoes)]
    }

    func history(_ filter: HistoryFilter = HistoryFilter(), assignments extra: [ActivityGearAssignment]? = nil,
             now: Date = day(31)) -> HistoryResult {
        let ledger = LedgerBuilder.build(LedgerInput(
            activities: activities, segments: segments, assignments: extra ?? assignments,
            installations: installations)).entries
        return HistoryQuery.run(filter, activities: activities, maintenance: maintenance, gear: gear,
                                installations: installations, ledger: ledger, now: now, calendar: utc)
    }
}

private let ride1 = id(1_001), ride2 = id(1_002), jog = id(1_003), lube = id(2_001), swap = id(2_002)

@Suite("HistoryQuery (SPEC S06: Timeline, Filter, Summen)")
struct HistoryQueryTests {

    @Test func mergesActivitiesAndMaintenanceNewestFirst() {
        #expect(World().history().entries.map(\.id) == [jog, swap, ride2, lube, ride1])
    }

    @Test func deletedActivitiesAreHidden() {
        var w = World()
        w.activities[2].deletedAt = day(30)
        let r = w.history()
        #expect(r.entries.map(\.id) == [swap, ride2, lube, ride1])
        #expect(r.summary.activities == 2)
    }

    @Test func sportFilterUsesGearCategoryForMaintenance() {
        #expect(World().history(HistoryFilter(category: .cycling)).entries.map(\.id) == [swap, ride2, lube, ride1])
        #expect(World().history(HistoryFilter(category: .running)).entries.map(\.id) == [jog])
    }

    @Test func periodCountsCalendarDaysIncludingToday() {
        // Heute = Tag 31, 12 Uhr: 7 Tage = Tag 25 (0 Uhr) bis heute, also noch mit dem Teilewechsel an Tag 25.
        let noon = day(31, hour: 12)
        #expect(World().history(HistoryFilter(period: .last7Days), now: noon).entries.map(\.id) == [jog, swap])
        #expect(World().history(HistoryFilter(period: .last30Days), now: noon).entries.map(\.id) == [jog, swap, ride2, lube, ride1])
        #expect(World().history(HistoryFilter(period: .last30Days), now: day(45)).entries.map(\.id) == [jog, swap, ride2])
    }

    @Test func thisYearAndLast12Months() {
        // day(0) ist der 1.1.2026; „heute“ der 15.1.2027.
        let now = day(379)
        #expect(World().history(HistoryFilter(period: .thisYear), now: now).entries.isEmpty)
        #expect(World().history(HistoryFilter(period: .last12Months), now: now).entries.map(\.id) == [jog, swap, ride2, lube])
    }

    @Test func gearFilterIncludesUsageOfMountedPartButOnlyItsOwnMaintenance() {
        // Die Kette fährt auf dem Rad mit: beide Fahrten zählen für sie. Der Teilewechsel am Rad betrifft sie nicht.
        #expect(World().history(HistoryFilter(gearID: chain)).entries.map(\.id) == [ride2, lube, ride1])
        #expect(World().history(HistoryFilter(gearID: bike)).entries.map(\.id) == [swap, ride2, ride1])
        #expect(World().history(HistoryFilter(gearID: shoes)).entries.map(\.id) == [jog])
    }

    @Test func eventTypeSeparatesMaintenanceFromPartChanges() {
        #expect(World().history(HistoryFilter(eventType: .activity)).entries.map(\.id) == [jog, ride2, ride1])
        #expect(World().history(HistoryFilter(eventType: .maintenance)).entries.map(\.id) == [lube])
        #expect(World().history(HistoryFilter(eventType: .partChange)).entries.map(\.id) == [swap])
    }

    @Test(arguments: [MaintenanceKind.partInstalled, .partRemoved, .partReplaced])
    func everyMountingEventIsAPartChange(kind: MaintenanceKind) {
        #expect(HistoryEntry.maintenance(event(9, bike, kind, at: day(1))).type == .partChange)
    }

    // MARK: Teilewechsel (SPEC S06 „Montagen und Austausche“): welches Teil, und im Verlauf dieses Teils sichtbar

    private let oldTire = id(4), newTire = id(5), wheel = id(6)

    @Test func installationNamesThePartAndShowsUpInItsOwnHistory() {
        var w = World()
        w.maintenance.append(event(3, bike, .partInstalled, at: day(0)))
        let installed = id(2_003)
        #expect(w.history().parts[installed] == PartChange(installed: chain))
        #expect(w.history(HistoryFilter(gearID: chain)).entries.map(\.id) == [ride2, lube, ride1, installed])
        #expect(w.history(HistoryFilter(gearID: chain)).summary.partChanges == 1)
        #expect(w.history(HistoryFilter(gearID: bike)).entries.map(\.id) == [swap, ride2, ride1, installed])
    }

    @Test func replacementShowsUpForTheOldAndTheNewPart() {
        var w = World()
        w.installations += [mount(oldTire, in: bike, from: day(0), to: day(25)), mount(newTire, in: bike, from: day(25))]
        #expect(w.history().parts[swap] == PartChange(removed: oldTire, installed: newTire))
        for part in [oldTire, newTire] {
            #expect(w.history(HistoryFilter(gearID: part, eventType: .partChange)).entries.map(\.id) == [swap])
        }
        #expect(w.history(HistoryFilter(gearID: chain, eventType: .partChange)).entries.isEmpty)
    }

    @Test func moveShowsRemovalAndInstallationOfTheMovedPart() {
        var w = World()
        w.installations = [mount(chain, in: bike, from: day(0), to: day(22)), mount(chain, in: wheel, from: day(22))]
        w.maintenance = [event(4, bike, .partRemoved, at: day(22)), event(5, wheel, .partInstalled, at: day(22))]
        let moved = w.history(HistoryFilter(gearID: chain, eventType: .partChange))
        #expect(Set(moved.entries.map(\.id)) == [id(2_004), id(2_005)])
        #expect(moved.parts[id(2_004)] == PartChange(removed: chain))
        #expect(moved.parts[id(2_005)] == PartChange(installed: chain))
    }

    /// Zwei Teile zum selben Zeitpunkt eingebaut (rückdatiert auf den Kauftag): je Ereignis genau ein Teil.
    @Test func simultaneousInstallationsGetOnePartEach() {
        var w = World()
        w.installations.append(mount(oldTire, in: bike, from: day(0)))
        w.maintenance = [event(6, bike, .partInstalled, at: day(0)), event(7, bike, .partInstalled, at: day(0))]
        let parts = w.history().parts
        #expect(Set([parts[id(2_006)]?.installed, parts[id(2_007)]?.installed]) == [chain, oldTire])
        for part in [chain, oldTire] {
            #expect(w.history(HistoryFilter(gearID: part)).summary.partChanges == 1)
        }
    }

    /// Montage nicht (mehr) vorhanden, etwa nach dem Löschen des Teils: Ereignis bleibt, ohne erfundenes Teil.
    @Test func partChangeWithoutInstallationNamesNoPart() {
        let r = World().history()
        #expect(r.parts[swap] == nil)
        #expect(r.entries.map(\.id).contains(swap))
    }

    @Test func filtersCombine() {
        let f = HistoryFilter(category: .cycling, period: .last30Days, gearID: bike, eventType: .activity)
        #expect(World().history(f, now: day(45)).entries.map(\.id) == [ride2])
    }

    @Test func summaryCountsAndSumsOnlyTheFilteredEntries() {
        let all = World().history().summary
        #expect(all.activities == 3 && all.maintenance == 1 && all.partChanges == 1)
        #expect(all.durationSeconds == .measured(4 * 3_600, isComplete: true))
        let running = World().history(HistoryFilter(category: .running)).summary
        #expect(running.activities == 1 && running.maintenance == 0 && running.partChanges == 0)
        #expect(running.distanceMeters == .measured(5_000, isComplete: true))
        #expect(running.durationSeconds == .measured(3_600, isComplete: true))
    }

    @Test func missingDistanceMakesTheSumIncompleteNotSmaller() {
        let s = World().history().summary
        #expect(s.distanceMeters == .measured(45_000, isComplete: false))
        #expect(s.activitiesWithoutDistance == 1)
    }

    @Test func onlyMissingDistanceIsNoDataNeverZero() {
        var w = World()
        w.activities[0].distanceMeters = nil
        let s = w.history(HistoryFilter(gearID: bike)).summary
        #expect(s.distanceMeters == .noData)
        #expect(s.activitiesWithoutDistance == 2)
    }

    @Test func withoutActivitiesThereIsNoZeroDistance() {
        let s = World().history(HistoryFilter(eventType: .maintenance)).summary
        #expect(s.activities == 0)
        #expect(s.distanceMeters == .noData && s.durationSeconds == .noData)
    }

    @Test func gearSumTakesOnlyTheSegmentOfThatGear() {
        // Koppeltraining: 50 km gesamt, davon 40 km Rad. Für das Rad zählen 40 km, nicht die ganze Aktivität.
        var w = World()
        w.maintenance = []
        w.activities = [activity(1, start: day(10), hours: 2, distance: 50_000, sport: SportType(rawValue: 82))]
        let ride = ActivitySegment(activityID: ride1, sportType: cycling, startAt: day(10),
                                   endAt: day(10, hour: 1), distanceMeters: 40_000)
        w.segments = [ride]
        let r = w.history(HistoryFilter(gearID: bike), assignments: [assign(w.activities[0], bike, segment: ride)])
        #expect(r.entries.map(\.id) == [ride1])
        #expect(r.summary.distanceMeters == .measured(40_000, isComplete: true))
        #expect(r.summary.durationSeconds == .measured(3_600, isComplete: true))
        #expect(r.summary.activitiesWithoutDistance == 0)
    }

    @Test func filterKnowsWhetherItIsActive() {
        #expect(!HistoryFilter().isActive)
        #expect(HistoryFilter(category: .running).isActive)
        #expect(HistoryFilter(period: .thisYear).isActive)
        #expect(HistoryFilter(gearID: bike).isActive)
        #expect(HistoryFilter(eventType: .activity).isActive)
    }
}
