/// The print a history entry leaves beside its figures: footprints or a tyre strip, longer for longer distances
/// (element catalogue, „Spur im Verlauf“). Without a distance, or for other sports, there is none.
public enum TrackPrint: Equatable, Sendable {
    case footprints(Int)
    case tyre(length: Double)

    public static func of(_ category: SportCategory, distanceMeters: Double?) -> TrackPrint? {
        guard let kilometres = distanceMeters.map({ $0 / 1_000 }) else { return nil }
        switch category {
        case .running, .walkingHiking: return .footprints(Int(min(4, max(2, (kilometres / 4).rounded()))))
        case .cycling: return .tyre(length: min(190, max(84, kilometres * 2.6)))
        default: return nil
        }
    }
}
