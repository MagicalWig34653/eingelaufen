import Testing
import Foundation
@testable import GearCore

private let bike = id(1), shoes = id(2), chain = id(3), helmet = id(4)

private func cost(_ n: Int, _ gear: UUID, _ minor: Int?, at: Date = day(5)) -> MaintenanceEvent {
    MaintenanceEvent(id: id(2_000 + n), gearID: gear, kind: .repaired, performedAt: at, costMinor: minor)
}

private func result(gear: [GearItem], maintenance: [MaintenanceEvent], activities: [ActivityRecord],
                    assignments: [ActivityGearAssignment]) -> CostResult {
    let ledger = LedgerBuilder.build(LedgerInput(activities: activities, segments: [], assignments: assignments,
                                                 installations: [])).entries
    let usage = UsageQuery(entries: ledger, installations: [], maintenance: maintenance, gear: gear)
    return CostSummary.run(gear: gear, maintenance: maintenance, usage: usage)
}

@Suite("CostSummary (SPEC 8.5: Gesamtkosten, Kosten/km nur mit Distanz)")
struct CostSummaryTests {
    private let ride1 = activity(1, start: day(10), distance: 40_000)
    private let ride2 = activity(2, start: day(20), distance: 60_000)

    @Test func totalIsPurchasePlusMaintenanceAndCostPerKmUsesMeasuredDistance() throws {
        let gear = [GearItem(id: bike, name: "Rad", category: .cycling, purchasePriceMinor: 100_000)]
        let r = result(gear: gear, maintenance: [cost(1, bike, 5_000), cost(2, bike, 2_500)],
                       activities: [ride1, ride2], assignments: [assign(ride1, bike), assign(ride2, bike)])
        let row = try #require(r.rows.first)
        #expect(row.purchaseMinor == 100_000)
        #expect(row.maintenanceMinor == 7_500)
        #expect(row.totalMinor == 107_500)
        #expect(row.distanceMeters == .measured(100_000, isComplete: true))
        #expect(row.perKilometer == .value(minorPerKilometer: 1_075))
        #expect(r.totalMinor == 107_500)
    }

    @Test func noDistanceMeansNoCostPerKmNeverZero() throws {
        let gear = [GearItem(id: bike, name: "Rad", category: .cycling, purchasePriceMinor: 100_000)]
        let r = result(gear: gear, maintenance: [], activities: [], assignments: [])
        let row = try #require(r.rows.first)
        #expect(row.totalMinor == 100_000)
        #expect(row.perKilometer == .noDistance)
    }

    @Test func activityWithoutDistanceMakesCostPerKmUnavailableNotTooLow() throws {
        let unknown = activity(3, start: day(30), distance: nil)
        let gear = [GearItem(id: bike, name: "Rad", category: .cycling, purchasePriceMinor: 100_000)]
        let r = result(gear: gear, maintenance: [], activities: [ride1, unknown],
                       assignments: [assign(ride1, bike), assign(unknown, bike)])
        let row = try #require(r.rows.first)
        #expect(row.distanceMeters == .measured(40_000, isComplete: false))
        #expect(row.perKilometer == .incompleteDistance)
    }

    @Test func missingPurchasePriceIsFlaggedAndNotInvented() throws {
        let gear = [GearItem(id: chain, name: "Kette", category: .cycling)]
        let r = result(gear: gear, maintenance: [cost(1, chain, 3_000)], activities: [ride1],
                       assignments: [assign(ride1, chain)])
        let row = try #require(r.rows.first)
        #expect(row.purchaseMinor == nil)
        #expect(row.totalMinor == 3_000)
        #expect(row.isPurchasePriceMissing)
        #expect(row.perKilometer == .value(minorPerKilometer: 75))
    }

    @Test func gearWithoutAnyCostHasNoRowAndIsCounted() {
        let gear = [GearItem(id: bike, name: "Rad", category: .cycling, purchasePriceMinor: 100_000),
                    GearItem(id: helmet, name: "Helm", category: .cycling)]
        let r = result(gear: gear, maintenance: [cost(1, helmet, nil)], activities: [], assignments: [])
        #expect(r.rows.map(\.gearID) == [bike])
        #expect(r.gearWithoutCost == 1)
    }

    @Test func zeroPriceIsAKnownPriceNotMissing() throws {
        let gear = [GearItem(id: bike, name: "Geschenk", category: .cycling, purchasePriceMinor: 0)]
        let r = result(gear: gear, maintenance: [cost(1, bike, 1_000)], activities: [], assignments: [])
        let row = try #require(r.rows.first)
        #expect(!row.isPurchasePriceMissing)
        #expect(row.totalMinor == 1_000)
    }

    @Test func rowsAreSortedByTotalDescendingAndNoCostsAtAllGivesNoTotal() {
        let gear = [GearItem(id: shoes, name: "Schuhe", category: .running, purchasePriceMinor: 12_000),
                    GearItem(id: bike, name: "Rad", category: .cycling, purchasePriceMinor: 100_000)]
        #expect(result(gear: gear, maintenance: [], activities: [], assignments: []).rows.map(\.gearID) == [bike, shoes])
        let empty = result(gear: [GearItem(id: bike, name: "Rad", category: .cycling)], maintenance: [],
                           activities: [], assignments: [])
        #expect(empty.rows.isEmpty)
        #expect(empty.totalMinor == nil)
    }

    @Test func purchasePriceSurvivesBackupRoundTripAndOldFilesStayReadable() throws {
        let item = GearItem(id: bike, name: "Rad", purchasePriceMinor: 99_900)
        let data = try JSONEncoder().encode(item)
        #expect(try JSONDecoder().decode(GearItem.self, from: data).purchasePriceMinor == 99_900)
        var json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "purchasePriceMinor")
        let old = try JSONSerialization.data(withJSONObject: json)
        #expect(try JSONDecoder().decode(GearItem.self, from: old).purchasePriceMinor == nil)
    }
}
