import Foundation

// Verlauf (SPEC S06): Aktivitäten und Wartungsereignisse als eine Timeline, gefiltert, mit Summen. Rein, ohne Systemuhr.
// Montagen und Austausche sind schon Wartungsereignisse (`ComponentPlanner`), darum keine eigene Quelle dafür.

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

public struct HistoryResult: Equatable, Sendable {
    /// Neueste zuerst.
    public var entries: [HistoryEntry] = []
    public var summary = HistorySummary()
}

public enum HistoryQuery {
    /// - Parameter ledger: nur für den Ausrüstungsfilter nötig (Einträge mindestens dieses Gegenstands).
    public static func run(_ filter: HistoryFilter, activities: [ActivityRecord], maintenance: [MaintenanceEvent],
                           gear: [GearItem], ledger: [UsageLedgerEntry], now: Date, calendar: Calendar) -> HistoryResult {
        HistoryResult()
    }
}
