import Foundation
import Testing
@testable import GearCore

/// M9.3 (docs/PLAN.md): 10,000 activities and 1,000 maintenance events. Limits are wall-clock, debug build.
@Suite(.serialized) struct PerformanceTests {

    /// Three bikes (one with a mounted chain), two shoes; every tenth activity open, the rest assigned.
    static let stock: GearDataset = {
        var d = GearDataset()
        let gear = (1...6).map { n in
            GearItem(id: id(n), name: "Gear \(n)", createdAt: day(-3_000), category: n <= 3 || n == 6 ? .cycling : .running)
        }
        d.gear = gear
        d.statusChanges = gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: day(-3_000)) }
        d.installations = [mount(id(6), in: id(1), from: day(-3_000))]
        for i in 0..<10_000 {
            let start = day(-i / 4 - 1, hour: (i % 4) * 4)
            let a = ActivityRecord(source: .healthKit, sourceID: "perf-\(i)", sportType: cycling, startAt: start,
                                   endAt: start.addingTimeInterval(3_600), distanceMeters: 20_000, durationSeconds: 3_600,
                                   sourceName: "Test")
            d.activities.append(a)
            if i % 10 != 0 {
                d.assignments.append(ActivityGearAssignment(activityID: a.id, gearID: gear[i % 3].id, origin: .manual, createdAt: start))
            }
        }
        d.maintenanceEvents = (0..<1_000).map { MaintenanceEvent(gearID: gear[$0 % 6].id, kind: .cleaned, performedAt: day(-$0 * 2)) }
        return d
    }()

    static func incoming(_ count: Int, prefix: String) -> [IncomingWorkout] {
        (0..<count).map { i in
            let start = day(10 + i / 4, hour: (i % 4) * 4)
            return IncomingWorkout(sourceID: "\(prefix)-\(i)", sportType: cycling, startAt: start,
                                   endAt: start.addingTimeInterval(3_600), distanceMeters: 20_000, durationSeconds: 3_600)
        }
    }

    private func measure<T>(_ name: String, limit: Duration, _ work: () -> T) -> T {
        var result: T!
        let took = ContinuousClock().measure { result = work() }
        print("MESSUNG Kern \(name): \(took.formatted(.units(allowed: [.milliseconds])))")
        #expect(took < limit, "\(name)")
        return result
    }

    @Test func ledgerRebuild() {
        let input = Self.stock.ledgerInput
        let result = measure("ledger rebuild", limit: .seconds(2)) { LedgerBuilder.build(input) }
        #expect(result.entries.count > 9_000)
    }

    /// First import: everything HealthKit has arrives as one batch.
    @Test func firstImportOfTenThousand() {
        var empty = GearDataset()
        empty.gear = Self.stock.gear
        empty.statusChanges = Self.stock.statusChanges
        let batch = ImportBatch(upserts: Self.incoming(10_000, prefix: "first"))
        let out = measure("first import", limit: .seconds(2)) { ImportReconciler.reconcile(empty, batch, now: day(3_000)) }
        #expect(out.inserted.count == 10_000)
    }

    /// Later batch on top of the large stock.
    @Test func batchIntoLargeStock() {
        let batch = ImportBatch(upserts: Self.incoming(100, prefix: "later"))
        let out = measure("batch of 100", limit: .seconds(1)) { ImportReconciler.reconcile(Self.stock, batch, now: day(3_000)) }
        #expect(out.inserted.count == 100)
    }

    @Test func historyOverEverything() {
        let d = Self.stock
        let result = measure("history", limit: .milliseconds(500)) {
            HistoryQuery.run(HistoryFilter(), activities: d.activities, maintenance: d.maintenanceEvents, gear: d.gear,
                             installations: d.installations, ledger: [], now: day(0), calendar: Calendar(identifier: .gregorian))
        }
        #expect(result.entries.count == 11_000)
    }
}
