import Foundation

// One lap of the track is the user's own limit (interval or measurement limit), never real wear.

public struct LimitStanding: Equatable, Sendable {
    public enum Source: Equatable, Sendable {
        case interval(IntervalStatus)
        case measurement
    }

    public var gearID: UUID
    /// Share of the own limit; 1 = reached, above 1 = exceeded.
    public var ratio: Double
    public var state: RuleState
    public var source: Source

    public init(gearID: UUID, ratio: Double, state: RuleState, source: Source) {
        self.gearID = gearID
        self.ratio = ratio
        self.state = state
        self.source = source
    }
}

public extension GearMaintenanceReport {
    /// The most urgent limit of this gear. `nil` = cannot be judged: no limit, no data, or one rule is incomplete
    /// while none of the others asks for a check (missing data never reads as fine, T-09).
    var standing: LimitStanding? {
        var options = intervals.compactMap { status -> LimitStanding? in
            guard status.state != .unknown, let ratio = status.fractionUsed else { return nil }
            return LimitStanding(gearID: gearID, ratio: ratio, state: status.state, source: .interval(status))
        }
        if let m = measurement, let limit = m.limit, limit > 0 {
            options.append(LimitStanding(gearID: gearID, ratio: m.value / limit,
                                         state: m.state == .limitReached ? .due : .belowInterval, source: .measurement))
        }
        guard let best = options.max(by: { ($0.state, $0.ratio) < ($1.state, $1.ratio) }) else { return nil }
        if best.state < .dueSoon, intervals.contains(where: { $0.state == .unknown }) { return nil }
        return best
    }
}

public enum LimitBoard {
    /// All judgeable gear, most urgent first (state, then share, then gear ID).
    public static func ranked(_ reports: [GearMaintenanceReport]) -> [LimitStanding] {
        reports.compactMap(\.standing).sorted {
            ($1.state, $1.ratio, $0.gearID.uuidString) < ($0.state, $0.ratio, $1.gearID.uuidString)
        }
    }

    public static func needingCheck(_ standings: [LimitStanding]) -> Int { standings.filter { $0.state >= .dueSoon }.count }
}

public extension LimitBoard {
    /// The gear to name when nothing can be judged: the first one still without a limit, otherwise the first one.
    static func focus(among gearIDs: [UUID], rules: [MaintenanceRule]) -> (gearID: UUID, needsLimit: Bool)? {
        let limited = Set(rules.filter(\.enabled).map(\.gearID))
        if let open = gearIDs.first(where: { !limited.contains($0) }) { return (open, true) }
        return gearIDs.first.map { ($0, false) }
    }

    /// The lane of a gear on a choice card: its own limit or the most urgent one of the parts mounted on it.
    static func standing(of gearID: UUID, parts: [UUID], in reports: [GearMaintenanceReport]) -> LimitStanding? {
        let ids = Set(parts).union([gearID])
        return ranked(reports.filter { ids.contains($0.gearID) }).first
    }
}
