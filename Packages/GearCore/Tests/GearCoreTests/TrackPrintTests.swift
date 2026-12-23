import Testing
@testable import GearCore

/// The print beside a history entry: its length shows the distance. Without a distance there is no print.
struct TrackPrintTests {
    @Test func runsShowTwoToFourFootprints() {
        #expect(TrackPrint.of(.running, distanceMeters: 1_000) == .footprints(2))
        #expect(TrackPrint.of(.running, distanceMeters: 12_000) == .footprints(3))
        #expect(TrackPrint.of(.walkingHiking, distanceMeters: 40_000) == .footprints(4))
    }

    @Test func ridesShowATyreAsLongAsTheDistanceWithinBounds() {
        #expect(TrackPrint.of(.cycling, distanceMeters: 10_000) == .tyre(length: 84))
        #expect(TrackPrint.of(.cycling, distanceMeters: 50_000) == .tyre(length: 130))
        #expect(TrackPrint.of(.cycling, distanceMeters: 312_000) == .tyre(length: 190))
    }

    @Test func noDistanceOrOtherSportShowsNoPrint() {
        #expect(TrackPrint.of(.cycling, distanceMeters: nil) == nil)
        #expect(TrackPrint.of(.running, distanceMeters: nil) == nil)
        #expect(TrackPrint.of(.swimming, distanceMeters: 2_000) == nil)
    }
}
