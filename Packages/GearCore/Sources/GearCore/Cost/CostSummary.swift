import Foundation

// Kostenansicht (SPEC 8.5): Gesamtkosten je Gegenstand = Kaufpreis + Wartungskosten, Kosten/km nur mit gemessener,
// vollständiger Distanz. Teile gehören zu ihrem Rad (Montage), Zeitraum und Sportart filtern wie im Verlauf (M9.1).
// Rein, ohne UI und Persistenz. Fehlende Werte bleiben `nil`, nie 0.

public enum CostPerKilometer: Equatable, Sendable {
    /// Cent je Kilometer (Bruchteile möglich).
    case value(minorPerKilometer: Double)
    /// Keine gemessene Distanz (oder 0 km): keine Zahl.
    case noDistance
    /// Mindestens eine Aktivität ohne Distanz: die Summe wäre eine Untergrenze, Kosten/km also zu hoch → keine Zahl.
    case incompleteDistance
    /// Nur geschätzte Distanz: nie Grundlage.
    case estimatedDistance
}

public struct CostFilter: Equatable, Sendable {
    public var period: HistoryPeriod
    /// Sportart des obersten Gegenstands (Teile folgen ihrem Rad).
    public var category: SportCategory?

    public init(period: HistoryPeriod = .all, category: SportCategory? = nil) {
        self.period = period
        self.category = category
    }

    public var isActive: Bool { self != CostFilter() }

    /// Beginn des Zeitraums; `nil` = unbegrenzt.
    public func start(now: Date, calendar: Calendar) -> Date? { period.start(now: now, calendar: calendar) }
}

public struct GearCost: Equatable, Sendable, Identifiable {
    public var gearID: UUID
    public var id: UUID { gearID }
    /// Kaufpreis, der in den Betrachtungszeitraum fällt; `nil`, wenn nicht erfasst oder außerhalb.
    public var purchaseMinor: Int?
    /// Summe der Wartungskosten im Zeitraum; `nil`, wenn keine Wartung einen Betrag hat.
    public var maintenanceMinor: Int?
    /// Eigene Kosten (Kaufpreis + Wartung); `nil`, wenn der Gegenstand selbst keinen Betrag hat (nur seine Teile).
    public var totalMinor: Int?
    /// Kosten der Teile, die an diesem Gegenstand montiert waren; `nil` ohne Teile mit Betrag.
    public var componentsMinor: Int?
    /// Die Teile mit eigenen Zeilen (größte Kosten zuerst).
    public var components: [GearCost]
    public var distanceMeters: Metric<Double>
    /// Bezogen auf `grandTotalMinor` (Gegenstand samt Teilen) und die Distanz des Gegenstands.
    public var perKilometer: CostPerKilometer
    /// Ein Kaufpreis ist gar nicht erfasst.
    public var isPurchasePriceMissing: Bool
    /// Ein Kaufpreis ist erfasst, zählt aber nicht in den gewählten Zeitraum (kein Kaufdatum oder außerhalb).
    public var isPurchaseOutsidePeriod: Bool

    /// Gegenstand samt Teilen.
    public var grandTotalMinor: Int { (totalMinor ?? 0) + (componentsMinor ?? 0) }
}

public struct CostResult: Equatable, Sendable {
    /// Oberste Gegenstände, größte Gesamtkosten (samt Teilen) zuerst; nur mit mindestens einem Betrag.
    public var rows: [GearCost] = []
    /// Summe aller obersten Zeilen (Teile sind darin schon enthalten, nichts doppelt); `nil` ohne bekannte Kosten.
    public var totalMinor: Int?
    /// Oberste Gegenstände ohne jeden Betrag (auch ohne Teile mit Betrag).
    public var gearWithoutCost = 0

    /// Zeile eines Gegenstands, auch wenn er als Teil unter einem anderen steht.
    public func row(for gearID: UUID) -> GearCost? {
        for row in rows {
            if row.gearID == gearID { return row }
            if let part = row.components.first(where: { $0.gearID == gearID }) { return part }
        }
        return nil
    }
}

public enum CostSummary {
    public static func run(_ filter: CostFilter = CostFilter(), gear: [GearItem], maintenance: [MaintenanceEvent],
                           usage: UsageQuery, installations: [Installation] = [],
                           now: Date = Date(), calendar: Calendar = .current) -> CostResult {
        run(filter, gear: gear, maintenance: maintenance, installations: installations,
            distances: Dictionary(gear.map { ($0.id, usage.lifetime(of: $0.id).distanceMeters) }, uniquingKeysWith: { a, _ in a }),
            now: now, calendar: calendar)
    }

    /// Mit schon berechneten Distanzen (die App liest sie aus den gespeicherten Lebenssummen oder rechnet sie mit
    /// `distances(ledger:period:…)` für einen Zeitraum). Ein Gegenstand ohne Eintrag gilt als „keine Daten“.
    public static func run(_ filter: CostFilter = CostFilter(), gear: [GearItem], maintenance: [MaintenanceEvent],
                           installations: [Installation] = [], distances: [UUID: Metric<Double>],
                           now: Date = Date(), calendar: Calendar = .current) -> CostResult {
        let start = filter.start(now: now, calendar: calendar)
        let events = Dictionary(grouping: maintenance.filter { start == nil || $0.performedAt >= start! }, by: \.gearID)
        let byID = Dictionary(gear.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

        // Ein Teil gehört zum Gegenstand seiner jüngsten Montage (und nur, wenn es beide gibt und kein Kreis entsteht).
        var parentOf: [UUID: UUID] = [:]
        for i in installations.sorted(by: { $0.startedAt < $1.startedAt }) where byID[i.parentGearID] != nil && byID[i.childGearID] != nil {
            parentOf[i.childGearID] = i.parentGearID
        }
        func hasCycle(_ id: UUID) -> Bool {
            var seen: Set<UUID> = [id], cur = id
            while let p = parentOf[cur] { if !seen.insert(p).inserted { return true }; cur = p }
            return false
        }
        for id in parentOf.keys where hasCycle(id) { parentOf[id] = nil }
        let children = Dictionary(grouping: parentOf.keys, by: { parentOf[$0]! })

        func own(_ item: GearItem) -> GearCost? {
            let amounts = (events[item.id] ?? []).compactMap(\.costMinor)
            let maintenanceSum = amounts.isEmpty ? nil : amounts.reduce(0, +)
            let priceInPeriod: Int? = {
                guard let price = item.purchasePriceMinor else { return nil }
                guard let start else { return price }
                guard let bought = item.purchaseDate, bought >= start else { return nil }
                return price
            }()
            let parts = (children[item.id] ?? []).compactMap { byID[$0] }.compactMap(own).sorted(by: ordered)
            guard priceInPeriod != nil || maintenanceSum != nil || !parts.isEmpty else { return nil }
            let total = (priceInPeriod != nil || maintenanceSum != nil) ? (priceInPeriod ?? 0) + (maintenanceSum ?? 0) : nil
            let partsSum = parts.isEmpty ? nil : parts.reduce(0) { $0 + $1.grandTotalMinor }
            let distance = distances[item.id] ?? .noData
            var row = GearCost(gearID: item.id, purchaseMinor: priceInPeriod, maintenanceMinor: maintenanceSum,
                               totalMinor: total, componentsMinor: partsSum, components: parts, distanceMeters: distance,
                               perKilometer: .noDistance, isPurchasePriceMissing: item.purchasePriceMinor == nil,
                               isPurchaseOutsidePeriod: item.purchasePriceMinor != nil && priceInPeriod == nil)
            row.perKilometer = perKilometer(row.grandTotalMinor, distance)
            return row
        }

        var result = CostResult()
        for item in gear where parentOf[item.id] == nil && (filter.category == nil || item.category == filter.category) {
            if let row = own(item) { result.rows.append(row) } else { result.gearWithoutCost += 1 }
        }
        result.rows.sort(by: ordered)
        result.totalMinor = result.rows.isEmpty ? nil : result.rows.reduce(0) { $0 + $1.grandTotalMinor }
        return result
    }

    /// Lebensdistanz je Gegenstand aus dem Ledger, nur Einträge ab Beginn des Zeitraums. Ohne Eintrag fehlt der Gegenstand.
    public static func distances(ledger: [UsageLedgerEntry], period: HistoryPeriod, now: Date,
                                 calendar: Calendar = .current) -> [UUID: Metric<Double>] {
        let start = period.start(now: now, calendar: calendar)
        let inside = ledger.filter { start == nil || $0.occurredAt >= start! }
        return Dictionary(grouping: inside, by: \.gearID).mapValues { UsageQuery.sum($0.map(\.distanceMeters)) }
    }

    private static func ordered(_ a: GearCost, _ b: GearCost) -> Bool {
        (a.grandTotalMinor, b.gearID.uuidString) > (b.grandTotalMinor, a.gearID.uuidString)
    }

    private static func perKilometer(_ total: Int, _ distance: Metric<Double>) -> CostPerKilometer {
        switch distance {
        case .noData: .noDistance
        case .estimate: .estimatedDistance
        case .measured(let meters, let complete):
            if !complete { .incompleteDistance }
            else if meters <= 0 { .noDistance }
            else { .value(minorPerKilometer: Double(total) / (meters / 1_000)) }
        }
    }
}
