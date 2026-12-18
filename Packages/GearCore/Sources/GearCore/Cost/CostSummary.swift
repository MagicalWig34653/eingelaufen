import Foundation

// Kostenansicht (SPEC 8.5): Gesamtkosten je Gegenstand = Kaufpreis + Wartungskosten, Kosten/km nur mit gemessener,
// vollständiger Distanz. Rein, ohne UI und Persistenz. Fehlende Werte bleiben `nil`, nie 0.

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

public struct GearCost: Equatable, Sendable, Identifiable {
    public var gearID: UUID
    public var id: UUID { gearID }
    public var purchaseMinor: Int?
    /// Summe der erfassten Wartungskosten; `nil`, wenn keine Wartung einen Betrag hat.
    public var maintenanceMinor: Int?
    public var totalMinor: Int
    public var distanceMeters: Metric<Double>
    public var perKilometer: CostPerKilometer
    /// Der Gesamtbetrag enthält keinen Kaufpreis (nicht erfasst): Hinweis in der Anzeige.
    public var isPurchasePriceMissing: Bool { purchaseMinor == nil }
}

public struct CostResult: Equatable, Sendable {
    /// Größte Gesamtkosten zuerst; nur Gegenstände mit mindestens einem Betrag.
    public var rows: [GearCost] = []
    /// Summe aller Zeilen; `nil`, wenn keine Kosten bekannt sind.
    public var totalMinor: Int?
    /// Gegenstände ohne jeden erfassten Betrag.
    public var gearWithoutCost = 0
}

public enum CostSummary {
    public static func run(gear: [GearItem], maintenance: [MaintenanceEvent], usage: UsageQuery) -> CostResult {
        run(gear: gear, maintenance: maintenance,
            distances: Dictionary(gear.map { ($0.id, usage.lifetime(of: $0.id).distanceMeters) }, uniquingKeysWith: { a, _ in a }))
    }

    /// Mit schon berechneten Lebensdistanzen (die App liest sie aus den gespeicherten Summen, ohne das Ledger zu laden).
    /// Ein Gegenstand ohne Eintrag gilt als „keine Daten“.
    public static func run(gear: [GearItem], maintenance: [MaintenanceEvent], distances: [UUID: Metric<Double>]) -> CostResult {
        let events = Dictionary(grouping: maintenance, by: \.gearID)
        var result = CostResult()
        for item in gear {
            let amounts = (events[item.id] ?? []).compactMap(\.costMinor)
            let maintenanceSum = amounts.isEmpty ? nil : amounts.reduce(0, +)
            guard item.purchasePriceMinor != nil || maintenanceSum != nil else {
                result.gearWithoutCost += 1
                continue
            }
            let total = (item.purchasePriceMinor ?? 0) + (maintenanceSum ?? 0)
            let distance = distances[item.id] ?? .noData
            result.rows.append(GearCost(gearID: item.id, purchaseMinor: item.purchasePriceMinor,
                                        maintenanceMinor: maintenanceSum, totalMinor: total,
                                        distanceMeters: distance, perKilometer: perKilometer(total, distance)))
        }
        result.rows.sort { ($0.totalMinor, $1.gearID.uuidString) > ($1.totalMinor, $0.gearID.uuidString) }
        result.totalMinor = result.rows.isEmpty ? nil : result.rows.reduce(0) { $0 + $1.totalMinor }
        return result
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
