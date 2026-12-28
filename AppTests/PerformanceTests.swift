import Foundation
import GearCore
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Eingelaufen

/// M9.3 (docs/PLAN.md): the writer and the screens against 10,000 activities and 1,000 maintenance events,
/// with a store on disk as on the device. Limits are wall-clock in the simulator (debug build).
@Suite(.serialized) struct PerformanceTests {

    /// GitHub's virtual Mac runs the same code two to five times slower; CI widens every limit by this factor
    /// (`app.yml`), a run on a real Mac keeps them as written.
    private static let factor = ProcessInfo.processInfo.environment["PERFORMANCE_LIMIT_FACTOR"].flatMap(Int.init) ?? 1

    private static func milliseconds(_ d: Duration) -> Int {
        Int(d.components.seconds * 1_000 + d.components.attoseconds / 1_000_000_000_000_000)
    }

    nonisolated(nonsending) private static func measure(_ name: String, limit: Duration,
                                                        _ work: nonisolated(nonsending) () async throws -> Void) async rethrows {
        let start = ContinuousClock.now
        try await work()
        let took = ContinuousClock.now - start
        let limit = limit * factor
        print("MESSUNG App \(name): \(milliseconds(took)) ms (Grenze \(milliseconds(limit)) ms)")
        #expect(took < limit, "\(name): \(milliseconds(took)) ms")
    }

    @MainActor
    private func hugeModel() async throws -> (AppModel, ModelContainer) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("perf-\(UUID().uuidString).store")
        let container = try Stores.makeContainer(inMemory: false, url: url)
        let model = AppModel(container: container, healthSource: DebugHealthSource(batches: []),
                             notificationCenter: RecordingNotificationCenter())
        try await model.persistence.load(Fixtures.huge)
        _ = try await model.persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .connected)),
                                              now: Fixtures.at(day: 0))
        return (model, container)
    }

    /// Import batches and taps (docs/PLAN.md: batch < 2 s, tap < 1 s).
    @MainActor @Test func writerStaysFastWithHugeStock() async throws {
        let (model, _) = try await hugeModel()
        let persistence = model.persistence
        let since = try await persistence.importState().since

        let incoming = (0..<100).map { i in
            let start = Fixtures.at(day: 1, hour: Double(i) / 10)
            return IncomingWorkout(sourceID: "batch-\(i)", sportType: SportCategory.cycling.defaultSportType, startAt: start,
                                   endAt: start.addingTimeInterval(3_600), distanceMeters: 20_000, durationSeconds: 3_600)
        }
        try await Self.measure("Import 100 neue", limit: .seconds(2)) {
            _ = try await persistence.commitImport(WorkoutChanges(batch: ImportBatch(upserts: incoming), anchor: Data([1])),
                                                   since: since, now: Fixtures.at(day: 2))
        }
        try await Self.measure("Import ohne Neues", limit: .seconds(2)) {
            _ = try await persistence.commitImport(WorkoutChanges(batch: ImportBatch(), anchor: Data([2])),
                                                   since: since, now: Fixtures.at(day: 2))
        }
        let pending = try #require(try await persistence.dataset().pendings.first { $0.state == .suggested })
        try await Self.measure("Zuordnen", limit: .seconds(1)) {
            _ = try await persistence.apply(.resolvePending(id: pending.id, action: .confirm(proposalRevision: pending.proposalRevision),
                                                            remember: false), now: Fixtures.at(day: 2))
        }
        let activity = try #require(try await persistence.dataset().activities.first)
        try await Self.measure("Aktivität löschen", limit: .seconds(1)) {
            _ = try await persistence.apply(.deleteActivity(activity.id), now: Fixtures.at(day: 2))
        }
    }

    /// The very first import: HealthKit delivers everything at once.
    @Test func firstImportOfTenThousand() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("perf-\(UUID().uuidString).store")
        let persistence = PersistenceActor(modelContainer: try Stores.makeContainer(inMemory: false, url: url))
        var gearOnly = Fixtures.huge
        gearOnly.activities = []; gearOnly.assignments = []; gearOnly.pendings = []
        try await persistence.load(gearOnly)
        _ = try await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .connected)),
                                        now: Fixtures.at(day: 0))
        let since = try await persistence.importState().since
        let incoming = (0..<10_000).map { i in
            let start = Fixtures.at(day: -Double(i / 4) - 1, hour: 9 + Double(i % 4) * 2)
            return IncomingWorkout(sourceID: "first-\(i)", sportType: SportCategory.cycling.defaultSportType, startAt: start,
                                   endAt: start.addingTimeInterval(3_600), distanceMeters: 20_000, durationSeconds: 3_600)
        }
        try await Self.measure("Erstimport 10.000", limit: .seconds(5)) {
            _ = try await persistence.commitImport(WorkoutChanges(batch: ImportBatch(upserts: incoming), anchor: Data([1])),
                                                   since: since, now: Fixtures.at(day: 0))
        }
    }

    /// First screen: build the view and lay it out on the main thread, as a tab switch or push does.
    @MainActor @Test func firstScreenWithHugeStock() async throws {
        let (model, container) = try await hugeModel()
        let bike = try #require(try await model.persistence.dataset().gear.first { $0.name == "Cube Agree" })
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        defer { window.isHidden = true }

        /// `content`: the read the screen fills itself with after its first layout; both count against the limit.
        func screen(_ name: String, _ view: some View, content: () throws -> Void = {}) async throws {
            try await Self.measure("Bildschirm \(name)", limit: .milliseconds(500)) {
                // A fresh context per screen, so no screen profits from rows another one loaded.
                let host = UIHostingController(rootView: NavigationStack { view }
                    .modelContext(ModelContext(container)).environment(model))
                window.rootViewController = host
                host.view.frame = window.bounds
                host.view.layoutIfNeeded()
                CATransaction.flush()
                try content()
            }
            window.rootViewController = nil
        }
        try await screen("Übersicht", OverviewView(showSettings: .constant(false), openGear: { _ in })) {
            _ = try OverviewData.load(ModelContext(container))
        }
        try await screen("Verlauf", HistoryView(showSettings: .constant(false))) {
            _ = try HistoryData.load(ModelContext(container), filter: HistoryFilter())
        }
        try await screen("Ausrüstung", GearListView(showSettings: .constant(false))) {
            _ = try GearTile.load(ModelContext(container))
        }
        try await screen("Gegenstand", GearDetailView(gearID: bike.id)) {
            _ = try GearLedger.load(ModelContext(container), gearID: bike.id)
        }
        try await screen("Kosten", CostView())
        try await screen("Posteingang", InboxView()) {
            _ = try InboxEntries.load(ModelContext(container))
        }
    }
}
