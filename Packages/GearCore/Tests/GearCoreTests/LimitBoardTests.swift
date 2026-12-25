import Foundation
import Testing
@testable import GearCore

/// One lap of the track is the user's own limit, never real wear. Without a usable limit there is no standing.
struct LimitBoardTests {
    private let gearID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

    private func interval(_ value: Metric<Double>, limit: Double, state: RuleState, kind: MaintenanceKind = .inspected) -> IntervalStatus {
        IntervalStatus(rule: MaintenanceRule(gearID: gearID, kind: kind, metric: .distance, intervalValue: limit),
                       baseline: .sinceTracking, value: value, state: state)
    }

    @Test func ratioIsShareOfOwnLimit() {
        let report = GearMaintenanceReport(gearID: gearID, intervals: [
            interval(.measured(500, isComplete: true), limit: 1_000, state: .belowInterval),
        ])
        #expect(report.standing?.ratio == 0.5)
        #expect(report.standing?.state == .belowInterval)
    }

    @Test func noRuleMeansNoStanding() {
        #expect(GearMaintenanceReport(gearID: gearID).standing == nil)
    }

    @Test func missingDataNeverReadsAsFine() {
        let report = GearMaintenanceReport(gearID: gearID, intervals: [
            interval(.measured(100, isComplete: true), limit: 1_000, state: .belowInterval),
            interval(.noData, limit: 1_000, state: .unknown, kind: .lubricated),
        ])
        #expect(report.standing == nil)
    }

    @Test func dueRuleWinsOverUnknownRule() {
        let report = GearMaintenanceReport(gearID: gearID, intervals: [
            interval(.noData, limit: 1_000, state: .unknown),
            interval(.measured(1_100, isComplete: false), limit: 1_000, state: .due, kind: .lubricated),
        ])
        #expect(report.standing?.state == .due)
        #expect(report.standing?.ratio == 1.1)
    }

    @Test func measurementLimitCounts() {
        let report = GearMaintenanceReport(gearID: gearID, measurement: MeasurementStatus(
            value: 0.5, measuredAt: .init(timeIntervalSince1970: 0), limit: 0.5, state: .limitReached))
        #expect(report.standing?.state == .due)
        #expect(report.standing?.source == .measurement)
    }

    @Test func rankedPutsMostUrgentFirstAndCountsDue() {
        func report(_ n: Int, _ value: Double, _ state: RuleState) -> GearMaintenanceReport {
            let id = UUID(uuidString: "00000000-0000-0000-0000-00000000000\(n)")!
            return GearMaintenanceReport(gearID: id, intervals: [
                IntervalStatus(rule: MaintenanceRule(gearID: id, kind: .inspected, metric: .distance, intervalValue: 100),
                               baseline: .sinceTracking, value: .measured(value, isComplete: true), state: state),
            ])
        }
        let reports = [report(1, 90, .belowInterval), report(2, 85, .dueSoon), report(3, 120, .due),
                       report(4, 10, .belowInterval), report(5, 40, .belowInterval)]
        let all = LimitBoard.ranked(reports)
        #expect(all.map { Int($0.ratio * 100) } == [120, 85, 90, 40, 10])
        #expect(LimitBoard.needingCheck(all) == 2)
    }
}

/// A choice card shows one lane per gear: its own, or the most urgent one of the parts mounted on it.
struct ChoiceStandingTests {
    private let bike = UUID(uuidString: "00000000-0000-0000-0000-00000000000A")!
    private let chain = UUID(uuidString: "00000000-0000-0000-0000-00000000000B")!
    private let shoe = UUID(uuidString: "00000000-0000-0000-0000-00000000000C")!

    private func report(_ id: UUID, _ value: Double, _ state: RuleState) -> GearMaintenanceReport {
        GearMaintenanceReport(gearID: id, intervals: [
            IntervalStatus(rule: MaintenanceRule(gearID: id, kind: .inspected, metric: .distance, intervalValue: 100),
                           baseline: .sinceTracking, value: .measured(value, isComplete: true), state: state),
        ])
    }

    @Test func mountedPartCanBeTheMostUrgentLane() {
        let reports = [report(bike, 20, .belowInterval), report(chain, 120, .due), report(shoe, 50, .belowInterval)]
        #expect(LimitBoard.standing(of: bike, parts: [chain], in: reports)?.gearID == chain)
        #expect(LimitBoard.standing(of: shoe, parts: [], in: reports)?.gearID == shoe)
    }

    @Test func noLimitAnywhereMeansNoLane() {
        #expect(LimitBoard.standing(of: bike, parts: [chain], in: [report(shoe, 50, .belowInterval)]) == nil)
    }

    @Test func focusNamesTheFirstGearStillWithoutALimit() {
        let a = UUID(), b = UUID()
        let rules = [MaintenanceRule(gearID: a, kind: .cleaned, metric: .distance, intervalValue: 100)]
        let focus = LimitBoard.focus(among: [a, b], rules: rules)
        #expect(focus?.gearID == b && focus?.needsLimit == true)
    }

    @Test func focusFallsBackToTheFirstGearWhenEveryOneHasALimit() {
        let a = UUID()
        let focus = LimitBoard.focus(among: [a], rules: [MaintenanceRule(gearID: a, kind: .cleaned, metric: .distance, intervalValue: 100)])
        #expect(focus?.gearID == a && focus?.needsLimit == false)
        #expect(LimitBoard.focus(among: [], rules: []) == nil)
    }

    @Test func switchedOffRuleIsNoLimit() {
        let a = UUID()
        let rule = MaintenanceRule(gearID: a, kind: .cleaned, metric: .distance, intervalValue: 100, enabled: false)
        #expect(LimitBoard.focus(among: [a], rules: [rule])?.needsLimit == true)
    }
}
