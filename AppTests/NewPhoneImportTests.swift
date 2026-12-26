import Foundation
import GearCore
import Testing
@testable import Eingelaufen

/// The first read on a new iPhone, through the app's own store: Health hands out other IDs there.
struct NewPhoneImportTests {
    @Test func workoutsUnderNewIDsAreStoredUnderThemAndNotAddedAgain() async throws {
        let container = try Stores.makeContainer(inMemory: true)
        let persistence = PersistenceActor(modelContainer: container)
        await Fixtures.apply("phoneChange", to: persistence)
        let before = try await persistence.dataset()
        let ledger = try await persistence.ledger()

        let changes = try await DebugHealthSource.scenario("phoneChangeRestored").fetchChanges(since: nil, anchor: nil)
        let summary = try await persistence.commitImport(changes, since: nil, now: Date())

        let after = try await PersistenceActor(modelContainer: container).dataset()
        #expect(summary.inserted == 1, "only the ride recorded after the move")
        #expect(after.activities.count == before.activities.count + 1)
        #expect(after.activities.compactMap(\.sourceID).sorted()
                == ["new-after-move", "new-old-ride", "new-ride", "new-run"])
        #expect(try await persistence.ledger() == ledger, "no kilometre counted twice")
    }
}
