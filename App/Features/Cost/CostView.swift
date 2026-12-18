import GearCore
import SwiftData
import SwiftUI

struct CostRoute: Hashable {}

/// Texte der Kostenansicht. Betrag in Cent, Währung wie bei den Wartungskosten die des Geräts.
enum CostText {
    static func money(_ minor: Int) -> String { DisplayNames.cost(minor: minor) }

    /// Eingabefeld: „1299,00“ → Cent. Leer = `.some(nil)` (Preis löschen), ungültig oder negativ = `nil`.
    static func parseAmount(_ text: String) -> Int?? {
        let t = text.trimmingCharacters(in: .whitespaces)
        if t.isEmpty { return .some(nil) }
        guard let v = ManualActivityView.number(t), v >= 0, v < 10_000_000 else { return nil }
        return .some(Int((v * 100).rounded()))
    }

    /// Vorbelegung des Eingabefelds ohne Währungszeichen.
    static func plainAmount(_ minor: Int) -> String {
        (Decimal(minor) / 100).formatted(.number.precision(.fractionLength(2)).grouping(.never))
    }

    /// Cent je km → „13,44 € pro km“ (unter 0,10 € mit drei Stellen, damit nicht „0,01“ aus 0,0075 wird).
    static func perKilometer(_ minorPerKm: Double) -> String {
        let euros = minorPerKm / 100
        let digits = euros < 0.1 ? 3 : 2
        let text = euros.formatted(.currency(code: Locale.current.currency?.identifier ?? "EUR").precision(.fractionLength(digits)))
        return String(localized: "\(text) pro km")
    }

    /// Statt einer Zahl immer der Grund, nie 0 (SPEC 8.5).
    static func perKilometer(_ state: CostPerKilometer) -> String {
        switch state {
        case .value(let minor): perKilometer(minor)
        case .noDistance: String(localized: "Kosten pro km: keine Distanz erfasst")
        case .incompleteDistance: String(localized: "Kosten pro km: Distanz unvollständig, keine Zahl")
        case .estimatedDistance: String(localized: "Kosten pro km: Distanz nur geschätzt, keine Zahl")
        }
    }

    static func summary(_ row: GearCost) -> String {
        var parts: [String] = []
        if let p = row.purchaseMinor { parts.append(String(localized: "Kaufpreis \(money(p))")) }
        if let m = row.maintenanceMinor { parts.append(String(localized: "Wartung \(money(m))")) }
        if row.isPurchasePriceMissing { parts.append(String(localized: "ohne Kaufpreis")) }
        return parts.joined(separator: " · ")
    }
}

/// Kosten (SPEC 8.5, M9.2): Gesamtkosten je Gegenstand, Kosten pro km nur mit gemessener, vollständiger Distanz.
/// Rechnet `CostSummary` im Kern; die Distanz kommt aus den gespeicherten Lebenssummen.
struct CostView: View {
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    @Query private var maintenance: [MaintenanceEventEntity]
    @Query private var summaries: [GearUsageSummaryEntity]

    var body: some View {
        let items = gear.map(\.value)
        let distances = Dictionary(summaries.map { ($0.gearID, $0.value.distanceMeters) }, uniquingKeysWith: { a, _ in a })
        let result = CostSummary.run(gear: items, maintenance: maintenance.map(\.value), distances: distances)
        let names = Dictionary(items.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        List {
            if let total = result.totalMinor {
                Section {
                    LabeledContent("Gesamtkosten", value: CostText.money(total))
                        .font(.headline)
                        .accessibilityIdentifier("costsTotal")
                } footer: {
                    Text("Kaufpreis plus erfasste Wartungskosten. Fehlende Beträge sind nicht mitgerechnet.")
                }
                Section("Je Ausrüstung") {
                    ForEach(result.rows) { row in
                        NavigationLink(value: GearRoute(id: row.gearID)) {
                            CostRow(name: names[row.gearID] ?? "", row: row)
                        }
                        .accessibilityIdentifier("costRow.\(names[row.gearID] ?? "")")
                    }
                }
                if result.gearWithoutCost > 0 {
                    Section {
                        Text(result.gearWithoutCost == 1 ? "1 Gegenstand ohne Kosten" : "\(result.gearWithoutCost) Gegenstände ohne Kosten")
                            .foregroundStyle(.secondary)
                    } footer: {
                        Text("Den Kaufpreis trägst du im Detail der Ausrüstung ein, Wartungskosten bei der Wartung.")
                    }
                }
            }
        }
        .overlay {
            if result.rows.isEmpty {
                ContentUnavailableView("Noch keine Kosten", systemImage: "eurosign.circle",
                                       description: Text("Trage bei einer Ausrüstung den Kaufpreis ein oder erfasse Kosten bei einer Wartung."))
            }
        }
        .accessibilityIdentifier("costsList")
        .navigationTitle("Kosten")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CostRow: View {
    let name: String
    let row: GearCost

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).font(.body.weight(.semibold))
                Spacer()
                Text(CostText.money(row.totalMinor)).font(.body.weight(.semibold))
            }
            Text(CostText.summary(row)).font(.footnote).foregroundStyle(.secondary)
            Text(CostText.perKilometer(row.perKilometer)).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(minHeight: 44, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
