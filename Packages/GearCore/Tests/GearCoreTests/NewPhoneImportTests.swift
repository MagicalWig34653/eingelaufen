import Testing
import Foundation
@testable import GearCore

// Moving to a new iPhone (docs/entscheidungen.md, 26.12.2026): the whole database comes with the iPhone backup, then
// Health is read again there. Health may hand out other IDs; nothing may appear or count twice.

private let bike = id(1)
private let phone = "com.apple.health.watch"

private func workout(_ sourceID: String, day start: Int, sport: SportType = cycling, source: String = phone,
                     hour: Int = 9) -> IncomingWorkout {
    let from = day(start, hour: hour)
    return IncomingWorkout(sourceID: sourceID, sportType: sport, startAt: from, endAt: from.addingTimeInterval(3_600),
                           distanceMeters: 20_000, durationSeconds: 3_600, sourceBundleID: source)
}

private let policy = EnginePolicy(autoAssignSoleCandidate: true)

private func read(_ upserts: [IncomingWorkout], into d: GearDataset) -> ReconcileOutput {
    ImportReconciler.reconcile(d, ImportBatch(upserts: upserts), now: day(60), policy: policy)
}

private func kilometres(_ d: GearDataset) -> UsageSummary {
    UsageQuery(entries: LedgerBuilder.build(d.ledgerInput).entries, installations: d.installations).lifetime(of: bike)
}

/// What the old phone held: three rides, one of them removed by the user.
private func restored() -> GearDataset {
    var d = GearDataset()
    d.gear = [GearItem(id: bike, name: "Bike", createdAt: day(0), category: .cycling)]
    var out = read([workout("a", day: 1), workout("b", day: 2), workout("c", day: 3)], into: d).dataset
    let removed = out.activities.firstIndex { $0.sourceID == "c" }!
    out.activities[removed].deletedAt = day(4)
    out.activities[removed].removedByUser = true
    return out
}

@Suite struct NewPhoneImportTests {
    @Test func sameWorkoutsUnderNewIDsAreNotAddedAgain() {
        let before = restored()
        let again = [workout("new-a", day: 1), workout("new-b", day: 2), workout("new-c", day: 3)]
        let out = read(again, into: before)

        #expect(out.inserted == [])
        #expect(out.pendingCreated == [] && out.autoAssigned == [] && out.mergeSuggestions == [])
        #expect(out.dataset.activities.map(\.id) == before.activities.map(\.id))
        #expect(out.dataset.activities.compactMap(\.sourceID).sorted() == ["new-a", "new-b", "new-c"])
        #expect(out.dataset.activities.first { $0.sourceID == "new-c" }?.deletedAt != nil, "stays removed")
        #expect(out.dataset.assignments == before.assignments)
        #expect(kilometres(out.dataset) == kilometres(before))
        #expect(read(again, into: out.dataset).isUnchanged)
    }

    /// Health on the new phone fills up over time: the rest arrives in a later read.
    @Test func laterPartsOfTheHealthSyncAreRecognisedToo() {
        let before = restored()
        let first = read([workout("new-a", day: 1)], into: before).dataset
        let out = read([workout("new-b", day: 2), workout("d", day: 30)], into: first)

        #expect(out.inserted.count == 1, "only the ride recorded after the move")
        #expect(out.dataset.activities.count == before.activities.count + 1)
    }

    @Test func otherWorkoutsAreStillAdded() {
        let before = restored()
        let others = [workout("later", day: 1, hour: 14), workout("run", day: 2, sport: run),
                      workout("copy", day: 1, source: "com.example.tracker")]
        let out = read(others, into: before)

        #expect(out.inserted.count == 3)
        #expect(out.dataset.activities.first { $0.sourceID == "a" } != nil)
    }

    /// The old ID is delivered as well: two workouts, not one with a new name.
    @Test func aWorkoutStillKnownUnderItsIDIsNotTaken() {
        let out = read([workout("a", day: 1), workout("twin", day: 1)], into: restored())
        #expect(out.inserted.count == 1)
    }

    @Test func anAnchorOnlyCountsOnTheDeviceThatMadeIt() {
        let stored = DeviceAnchor.seal(Data([1, 2, 3]), device: "old phone")
        #expect(DeviceAnchor.open(stored, device: "old phone") == Data([1, 2, 3]))
        #expect(DeviceAnchor.open(stored, device: "new phone") == nil)
        #expect(DeviceAnchor.open(stored, device: nil) == nil)
        // Stored by an earlier build, without a device: read from the start once.
        #expect(DeviceAnchor.open(Data([1, 2, 3]), device: "old phone") == nil)
        #expect(DeviceAnchor.open(nil, device: "old phone") == nil)
    }
}
