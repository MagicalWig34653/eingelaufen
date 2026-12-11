import Foundation

// Verlauf (SPEC S06): Aktivitäten und Wartungsereignisse als eine Timeline, gefiltert, mit Summen. Rein, ohne Systemuhr.
// Montagen und Austausche sind schon Wartungsereignisse (`ComponentPlanner`), darum keine eigene Quelle dafür.
// Das Ereignis hängt am Elternteil; welches Teil gemeint ist, steht in der Montage mit demselben Zeitstempel.

public enum HistoryEventType: String, CaseIterable, Sendable {
    case activity, maintenance, partChange
}

public enum HistoryPeriod: String, CaseIterable, Sendable {
    case all, last7Days, last30Days, last12Months, thisYear
}

public struct HistoryFilter: Equatable, Sendable {
    /// Sportart: bei Aktivitäten ihre eigene, bei Wartungen die Kategorie des Gegenstands.
    public var category: SportCategory?
    public var period: HistoryPeriod
    public var gearID: UUID?
    public var eventType: HistoryEventType?

    public init(category: SportCategory? = nil, period: HistoryPeriod = .all,
                gearID: UUID? = nil, eventType: HistoryEventType? = nil) {
        self.category = category
        self.period = period
        self.gearID = gearID
        self.eventType = eventType
    }

    public var isActive: Bool { self != HistoryFilter() }
}

public enum HistoryEntry: Equatable, Sendable, Identifiable {
    case activity(ActivityRecord)
    case maintenance(MaintenanceEvent)

    public var id: UUID {
        switch self {
        case .activity(let a): a.id
        case .maintenance(let m): m.id
        }
    }

    public var date: Date {
        switch self {
        case .activity(let a): a.startAt
        case .maintenance(let m): m.performedAt
        }
    }

    public var type: HistoryEventType {
        switch self {
        case .activity: .activity
        case .maintenance(let m):
            switch m.kind {
            case .partInstalled, .partRemoved, .partReplaced: .partChange
            case .cleaned, .lubricated, .inspected, .wearMeasured, .repaired, .custom: .maintenance
            }
        }
    }
}

/// Summen über genau die gefilterten Einträge. Ohne Aktivität oder ohne Messwert `.noData`, nie `0`.
public struct HistorySummary: Equatable, Sendable {
    public var activities = 0
    public var maintenance = 0
    public var partChanges = 0
    public var activitiesWithoutDistance = 0
    public var distanceMeters: Metric<Double> = .noData
    public var durationSeconds: Metric<Double> = .noData
}

/// Welche Teile ein Montage-Ereignis betrifft.
public struct PartChange: Equatable, Sendable {
    public var removed: UUID?
    public var installed: UUID?
    public init(removed: UUID? = nil, installed: UUID? = nil) {
        self.removed = removed
        self.installed = installed
    }
}

public struct HistoryResult: Equatable, Sendable {
    /// Neueste zuerst.
    public var entries: [HistoryEntry] = []
    public var summary = HistorySummary()
    /// Je Montage-Ereignis (Schlüssel: ID des Wartungsereignisses) die betroffenen Teile.
    public var parts: [UUID: PartChange] = [:]
}

public enum HistoryQuery {
    /// - Parameter ledger: nur für den Ausrüstungsfilter nötig (Einträge mindestens dieses Gegenstands).
    public static func run(_ filter: HistoryFilter, activities: [ActivityRecord], maintenance: [MaintenanceEvent],
                           gear: [GearItem], installations: [Installation], ledger: [UsageLedgerEntry],
                           now: Date, calendar: Calendar) -> HistoryResult {
        let categories = Dictionary(gear.map { ($0.id, $0.category) }, uniquingKeysWith: { first, _ in first })
        // Ausrüstungsfilter über das Ledger: damit zählt auch ein montiertes Teil mit, und bei Mehrsport nur sein Segment.
        let usage = filter.gearID.map { id in Dictionary(grouping: ledger.filter { $0.gearID == id }, by: \.activityID) }
        let start = filter.period.start(now: now, calendar: calendar)
        let parts = partChanges(maintenance, installations: installations)
        func fits(_ entry: HistoryEntry) -> Bool {
            (filter.eventType == nil || entry.type == filter.eventType) && (start.map { entry.date >= $0 } ?? true)
        }

        var entries: [HistoryEntry] = activities.compactMap { a in
            guard a.deletedAt == nil, usage == nil || usage?[a.id] != nil,
                  filter.category == nil || SportCatalog.category(for: a.sportType) == filter.category else { return nil }
            let entry = HistoryEntry.activity(a)
            return fits(entry) ? entry : nil
        }
        entries += maintenance.compactMap { m in
            // Zum Gegenstand gehört auch der Ein- oder Ausbau von ihm selbst, der am Elternteil gebucht ist.
            guard filter.gearID == nil || m.gearID == filter.gearID
                    || parts[m.id]?.removed == filter.gearID || parts[m.id]?.installed == filter.gearID,
                  filter.category == nil || categories[m.gearID] == filter.category else { return nil }
            let entry = HistoryEntry.maintenance(m)
            return fits(entry) ? entry : nil
        }
        entries.sort { a, b in a.date != b.date ? a.date > b.date : a.id.uuidString < b.id.uuidString }
        return HistoryResult(entries: entries, summary: summarize(entries, usage: usage), parts: parts)
    }

    /// `ComponentPlanner` schreibt Ereignis und Montage mit gleichem Elternteil und Zeitpunkt. Je Ereignis wird eine
    /// Montage verbraucht, damit gleichzeitig eingebaute Teile (rückdatiert) einzeln erscheinen.
    // ponytail: Austausch und separater Einbau am selben Elternteil in derselben Sekunde könnten die Namen tauschen;
    // dann braucht das Ereignis selbst einen Teilbezug (Schemaänderung samt Sicherungsformat).
    private static func partChanges(_ maintenance: [MaintenanceEvent], installations: [Installation]) -> [UUID: PartChange] {
        struct Spot: Hashable { var parent: UUID; var at: Date }
        var started: [Spot: [UUID]] = [:], ended: [Spot: [UUID]] = [:]
        for i in installations.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            started[Spot(parent: i.parentGearID, at: i.startedAt), default: []].append(i.childGearID)
            if let end = i.endedAt { ended[Spot(parent: i.parentGearID, at: end), default: []].append(i.childGearID) }
        }
        var result: [UUID: PartChange] = [:]
        for m in maintenance.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            let spot = Spot(parent: m.gearID, at: m.performedAt)
            var change = PartChange()
            if m.kind == .partRemoved || m.kind == .partReplaced { change.removed = ended[spot]?.popLast() }
            if m.kind == .partInstalled || m.kind == .partReplaced { change.installed = started[spot]?.popLast() }
            if change != PartChange() { result[m.id] = change }
        }
        return result
    }

    private static func summarize(_ entries: [HistoryEntry], usage: [UUID: [UsageLedgerEntry]]?) -> HistorySummary {
        var s = HistorySummary()
        var distances: [Double?] = [], durations: [Double?] = []
        for entry in entries {
            switch entry {
            case .activity(let a):
                s.activities += 1
                // Mit Ausrüstungsfilter zählt, was für diesen Gegenstand verbucht ist, sonst die Aktivität selbst.
                let booked = usage?[a.id]
                let distance = booked?.map(\.distanceMeters) ?? [a.distanceMeters]
                if distance.contains(nil) { s.activitiesWithoutDistance += 1 }
                distances += distance
                durations += booked?.map(\.durationSeconds) ?? [a.durationSeconds]
            case .maintenance:
                if entry.type == .partChange { s.partChanges += 1 } else { s.maintenance += 1 }
            }
        }
        if s.activities > 0 {
            s.distanceMeters = UsageQuery.sum(distances)
            s.durationSeconds = UsageQuery.sum(durations)
        }
        return s
    }
}

extension HistoryPeriod {
    /// Erster Zeitpunkt des Zeitraums (Kalendertage, heute eingeschlossen); `nil` = unbegrenzt.
    func start(now: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: now)
        return switch self {
        case .all: nil
        case .last7Days: calendar.date(byAdding: .day, value: -6, to: today)
        case .last30Days: calendar.date(byAdding: .day, value: -29, to: today)
        case .last12Months: calendar.date(byAdding: .year, value: -1, to: today)
        case .thisYear: calendar.dateInterval(of: .year, for: now)?.start
        }
    }
}
