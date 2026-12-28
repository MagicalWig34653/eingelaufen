import Testing
import Foundation
@testable import GearCore

private let shoe = id(8)

/// Existing data as stored before the change: a plain "inspect every 600 km" rule and past inspections.
private func status(limitKm: Double = 600, checks: [Int] = [], rides: [(day: Int, km: Double?)],
                    kind: MaintenanceKind = .inspected, metric: UsageMetricKind = .distance) -> IntervalStatus {
    let acts = rides.enumerated().map { activity($0.offset + 1, start: day($0.element.day), distance: $0.element.km.map { $0 * 1_000 }) }
    let entries = LedgerBuilder.build(LedgerInput(activities: acts, assignments: acts.map { assign($0, shoe) })).entries
    let rule = MaintenanceRule(id: id(900), gearID: shoe, kind: kind, metric: metric,
                               intervalValue: metric == .distance ? limitKm * 1_000 : limitKm)
    return MaintenanceEvaluator.report(gearID: shoe, rules: [rule],
                                       events: checks.map { MaintenanceEvent(gearID: shoe, kind: kind, performedAt: day($0)) },
                                       entries: entries, installations: [], gear: [], now: day(90)).intervals[0]
}

@Suite("Inspection keeps the profile; only a new part starts at zero (card C17F13FB)")
struct InspectionTests {

    @Test("Existing data: the check stays due at the same distance, the lane counts from the start of the part")
    func existingDataIsTakenOver() {
        let s = status(checks: [10], rides: [(5, 450), (20, 100)])
        #expect(s.value == .measured(100_000, isComplete: true))
        #expect(s.total == 550_000)
        #expect(s.target == 1_050_000)
        #expect(s.state == .belowInterval)
        #expect(s.fractionUsed == 550_000.0 / 1_050_000)
        #expect(status(checks: [10], rides: [(5, 450), (20, 600)]).state == .due)
        #expect(status(checks: [10], rides: [(5, 450), (20, 599)]).state == .belowInterval)
    }

    @Test("Several checks: the latest one carries the distance")
    func latestCheckWins() {
        let s = status(checks: [10, 30], rides: [(5, 200), (20, 300), (40, 50)])
        #expect(s.total == 550_000)
        #expect(s.target == 1_100_000)
    }

    @Test("Right after a check the lane does not jump back to new")
    func checkDoesNotResetProfile() {
        let s = status(limitKm: 200, checks: [10], rides: [(5, 600)])
        #expect(s.fractionUsed == 0.75)
        #expect(s.target == 800_000)
    }

    @Test("Never checked (also a new part): counts from zero against the limit itself")
    func neverChecked() {
        let s = status(rides: [(5, 150)])
        #expect(s.total == 150_000 && s.target == 600_000 && s.fractionUsed == 0.25)
        #expect(status(rides: []).fractionUsed == 0)
    }

    @Test("Older rides without distance do not hide a complete count since the check")
    func unknownDistanceBeforeCheck() {
        let s = status(checks: [10], rides: [(4, nil), (5, 450), (20, 100)])
        #expect(s.state == .belowInterval)
        #expect(s.total == 550_000)
    }

    @Test("Greasing still starts again from zero; calendar checks too")
    func otherRulesKeepResetting() {
        let lube = status(checks: [10], rides: [(5, 450), (20, 100)], kind: .lubricated)
        #expect(lube.total == 100_000 && lube.target == 600_000)
        let calendar = status(limitKm: 100, checks: [10], rides: [(5, 450)], metric: .calendarAge)
        #expect(calendar.total == 80 && calendar.target == 100)
    }

    @Test("The entered distance becomes the step of every distance check rule; lead never exceeds it")
    func nextCheckUpdatesRules() {
        let check = MaintenanceRule(id: id(900), gearID: shoe, kind: .inspected, metric: .distance,
                                    intervalValue: 600_000, warningLeadValue: 100_000, enabled: false)
        let others = [MaintenanceRule(id: id(901), gearID: shoe, kind: .lubricated, metric: .distance, intervalValue: 300_000),
                      MaintenanceRule(id: id(902), gearID: shoe, kind: .inspected, metric: .calendarAge, intervalValue: 30),
                      MaintenanceRule(id: id(903), gearID: id(9), kind: .inspected, metric: .distance, intervalValue: 1_000)]
        let changed = MaintenanceEntry.nextCheckRules(gearID: shoe, distanceMeters: 50_000, rules: [check] + others, newRuleID: id(950))
        #expect(changed == [MaintenanceRule(id: id(900), gearID: shoe, kind: .inspected, metric: .distance,
                                            intervalValue: 50_000, warningLeadValue: 50_000)])
    }

    @Test("Without a distance check rule one is created; nonsense distances change nothing")
    func nextCheckCreatesRule() {
        #expect(MaintenanceEntry.nextCheckRules(gearID: shoe, distanceMeters: 300_000, rules: [], newRuleID: id(950))
                == [MaintenanceRule(id: id(950), gearID: shoe, kind: .inspected, metric: .distance, intervalValue: 300_000)])
        for bad in [0.0, -1, .nan, .infinity] {
            #expect(MaintenanceEntry.nextCheckRules(gearID: shoe, distanceMeters: bad, rules: [], newRuleID: id(950)).isEmpty)
        }
    }
}
