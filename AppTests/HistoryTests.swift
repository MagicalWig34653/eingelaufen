import Foundation
import GearCore
import Testing
@testable import Eingelaufen

/// Verlauf (SPEC S06): Was die echten Befehle schreiben, kommt in der Timeline an, mit Ledger für den Ausrüstungsfilter.
@Suite struct HistoryTests {
    @Test func commandsShowUpAsTimelineWithSumsPerGear() async throws {
        let p = try makePersistence()
        let bike = GearItem(name: "Canyon Endurace", createdAt: day(-30), category: .cycling, subtype: .roadBike)
        let chain = GearItem(name: "Kette", createdAt: day(-30), category: .cycling)
        let now = day(30)
        _ = try await p.apply(.createGear(bike), now: now)
        _ = try await p.apply(.createGear(chain), now: now)
        _ = try await p.apply(.mountComponent(child: chain.id, parent: bike.id, at: day(1)), now: now)
        _ = try await p.apply(.addManualActivity(ManualActivityInput(
            sportType: SportCategory.cycling.defaultSportType, startAt: day(5), durationSeconds: 3_600,
            distanceMeters: 30_000, gearIDs: [bike.id])), now: now)
        _ = try await p.apply(.recordMaintenance(MaintenanceInput(gearID: chain.id, kind: .lubricated, performedAt: day(7))), now: now)
        _ = try await p.apply(.addManualActivity(ManualActivityInput(
            sportType: SportCategory.cycling.defaultSportType, startAt: day(9), durationSeconds: 1_800,
            distanceMeters: nil, gearIDs: [bike.id])), now: now)
        let new = GearItem(name: "Neue Kette", createdAt: day(10), category: .cycling)
        _ = try await p.apply(.replaceComponent(old: chain.id, with: new, oldBecomes: .retired, at: day(10)), now: now)

        let data = try await p.dataset()
        let ledger = try await p.ledger()
        func history(_ filter: HistoryFilter) -> HistoryResult {
            HistoryQuery.run(filter, activities: data.activities, maintenance: data.maintenanceEvents, gear: data.gear,
                             installations: data.installations, ledger: ledger, now: now, calendar: .current)
        }

        let all = history(HistoryFilter())
        #expect(all.entries.map(\.type) == [.partChange, .activity, .maintenance, .activity, .partChange])
        #expect(all.summary.distanceMeters == .measured(30_000, isComplete: false))

        // Im Verlauf der alten Kette: Einbau, Fahrten, Schmieren, Austausch.
        let oldChain = history(HistoryFilter(gearID: chain.id))
        #expect(oldChain.entries.map(\.type) == [.partChange, .activity, .maintenance, .activity, .partChange])
        #expect(oldChain.summary.activities == 2 && oldChain.summary.activitiesWithoutDistance == 1)
        let swap = try #require(oldChain.entries.first)
        #expect(oldChain.parts[swap.id] == PartChange(removed: chain.id, installed: new.id))
        let mounting = try #require(oldChain.entries.last)
        #expect(oldChain.parts[mounting.id] == PartChange(installed: chain.id))

        // Die neue Kette ist noch nie gefahren: nur ihr Einbau durch den Austausch, keine erfundene 0.
        let fresh = history(HistoryFilter(gearID: new.id))
        #expect(fresh.entries.map(\.id) == [swap.id] && fresh.summary.distanceMeters == .noData)
    }
}
