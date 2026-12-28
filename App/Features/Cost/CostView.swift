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

    static let invalidAmount = String(localized: "Bitte gib einen Betrag wie 129,90 ein.")

    /// Vorbelegung des Eingabefelds ohne Währungszeichen.
    static func plainAmount(_ minor: Int) -> String {
        (Decimal(minor) / 100).formatted(.number.precision(.fractionLength(2)).grouping(.never))
    }

    /// Cent je km → „13,44 €“ (unter 0,10 € mit drei Stellen, damit nicht „0,01“ aus 0,0075 wird).
    static func perKilometerAmount(_ minorPerKm: Double) -> String {
        let euros = minorPerKm / 100
        let digits = euros < 0.1 ? 3 : 2
        return euros.formatted(.currency(code: Locale.current.currency?.identifier ?? "EUR").precision(.fractionLength(digits)))
    }

    /// Statt einer Zahl immer der Grund, nie 0 (SPEC 8.5). Ohne Vorsatz „Kosten pro km“.
    static func perKilometerValue(_ state: CostPerKilometer) -> String {
        switch state {
        case .value(let minor): perKilometerAmount(minor)
        case .noDistance: String(localized: "keine Distanz erfasst")
        case .incompleteDistance: String(localized: "Distanz unvollständig, keine Zahl")
        case .estimatedDistance: String(localized: "Distanz nur geschätzt, keine Zahl")
        }
    }

    static func perKilometer(_ state: CostPerKilometer) -> String {
        if case .value(let minor) = state { return String(localized: "\(perKilometerAmount(minor)) pro km") }
        return String(localized: "Kosten pro km: \(perKilometerValue(state))")
    }

    static func summary(_ row: GearCost) -> String {
        var parts: [String] = []
        if let p = row.purchaseMinor { parts.append(String(localized: "Kaufpreis \(money(p))")) }
        if let m = row.maintenanceMinor { parts.append(String(localized: "Wartung \(money(m))")) }
        if let c = row.componentsMinor { parts.append(String(localized: "Teile \(money(c))")) }
        if row.isPurchasePriceMissing { parts.append(String(localized: "ohne Kaufpreis")) }
        if row.isPurchaseOutsidePeriod { parts.append(String(localized: "Kaufpreis nicht im Zeitraum")) }
        return parts.joined(separator: " · ")
    }
}

/// Kosten (SPEC 8.5, M9.2): Gesamtkosten je Ausrüstung samt Teilen, Kosten pro km nur mit gemessener, vollständiger
/// Distanz, filterbar nach Zeitraum und Sportart (wie der Verlauf). Rechnet `CostSummary` im Kern.
struct CostView: View {
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    @State private var filter = CostFilter()
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Nur Sportarten, zu denen es Ausrüstung gibt (plus die gerade gewählte).
    private var categories: [SportCategory] {
        var found = Set(gear.map { SportCategory(rawValue: $0.categoryRaw) ?? .other })
        if let selected = filter.category { found.insert(selected) }
        return SportCategory.allCases.filter(found.contains)
    }

    var body: some View {
        List {
            Group {
                Section {
                    choice("Sportart", value: filter.category.map(DisplayNames.name(for:)) ?? String(localized: "Alle Sportarten"),
                           selection: $filter.category) {
                        Text("Alle Sportarten").tag(SportCategory?.none)
                        ForEach(categories, id: \.self) { Text(DisplayNames.name(for: $0)).tag(Optional($0)) }
                    }
                    .accessibilityIdentifier("costSport")
                    choice("Zeitraum", value: DisplayNames.name(for: filter.period), selection: $filter.period) {
                        ForEach(HistoryPeriod.allCases, id: \.self) { Text(DisplayNames.name(for: $0)).tag($0) }
                    }
                    .accessibilityIdentifier("costPeriod")
                } footer: {
                    if filter.period != .all {
                        Text("Wartungskosten zählen nach dem Datum der Wartung. Ein Kaufpreis zählt nur mit Kaufdatum im Zeitraum.")
                            .foregroundStyle(Theme.muted)
                    }
                }
                CostSections(filter: $filter)
            }
            .panelRows()
        }
        .paperList()
        .accessibilityIdentifier("costsList")
        .navigationTitle("Kosten")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Like a menu picker, but with a readable value and below the name at the largest text sizes, never cut off.
    private func choice<Value: Hashable>(_ title: LocalizedStringKey, value: String, selection: Binding<Value>,
                                         @ViewBuilder options: () -> some View) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        return Menu {
            Picker(title, selection: selection, content: options).pickerStyle(.inline)
        } label: {
            layout {
                Text(title).foregroundStyle(Theme.text)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                HStack(spacing: 4) {
                    Text(value)
                    Image(systemName: "chevron.up.chevron.down").font(.footnote).accessibilityHidden(true)
                }
                .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
    }
}

/// Eigene Ansicht, damit das Ledger nur für einen gewählten Zeitraum gelesen wird.
private struct CostSections: View {
    @Binding var filter: CostFilter
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    @Query private var maintenance: [MaintenanceEventEntity]
    @Query private var installations: [InstallationEntity]
    @Query private var summaries: [GearUsageSummaryEntity]
    @Query private var ledger: [LedgerEntryEntity]

    init(filter: Binding<CostFilter>) {
        _filter = filter
        // Ohne Zeitraum reichen die gespeicherten Lebenssummen: eine Zeit, die es nicht gibt, liefert kein Ledger.
        let start = filter.wrappedValue.start(now: Date(), calendar: .current) ?? .distantFuture
        _ledger = Query(filter: #Predicate<LedgerEntryEntity> { $0.occurredAt >= start })
    }

    var body: some View {
        let items = gear.map(\.value)
        let now = Date()
        let distances: [UUID: Metric<Double>] = filter.period == .all
            ? Dictionary(summaries.map { ($0.gearID, $0.value.distanceMeters) }, uniquingKeysWith: { a, _ in a })
            : CostSummary.distances(ledger: ledger.map(\.value), period: filter.period, now: now)
        let result = CostSummary.run(filter, gear: items, maintenance: maintenance.map(\.value),
                                     installations: installations.map(\.value), distances: distances, now: now)
        let names = Dictionary(items.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        if let total = result.totalMinor {
            Section {
                HStack {
                    Text("Gesamtkosten").font(.headline)
                    Spacer()
                    Text(CostText.money(total)).font(.title3.bold())
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("costsTotal")
            } footer: {
                Text("Kaufpreis plus erfasste Wartungskosten, Teile beim Rad mitgerechnet. Fehlende Beträge sind nicht mitgerechnet.")
                    .foregroundStyle(Theme.muted)
            }
            Section("Je Ausrüstung") {
                ForEach(result.rows) { row in
                    link(row, names: names, partOf: nil)
                    ForEach(row.components) { part in link(part, names: names, partOf: names[row.gearID]) }
                }
            }
            if result.gearWithoutCost > 0 {
                Section {
                    Text(result.gearWithoutCost == 1 ? "1 Gegenstand ohne Kosten" : "\(result.gearWithoutCost) Gegenstände ohne Kosten")
                        .foregroundStyle(Theme.muted)
                } footer: {
                    Text("Den Kaufpreis trägst du im Detail der Ausrüstung ein, Wartungskosten bei der Wartung.")
                        .foregroundStyle(Theme.muted)
                }
            }
        } else {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "eurosign.circle").font(.largeTitle).foregroundStyle(Theme.muted)
                    Text(filter.isActive ? "Keine Kosten für diesen Filter" : "Noch keine Kosten").font(.headline)
                    Text(filter.isActive ? "Im gewählten Zeitraum oder für diese Sportart gibt es keine erfassten Beträge."
                         : "Trage bei einer Ausrüstung den Kaufpreis ein oder erfasse Kosten bei einer Wartung.")
                        .font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    if filter.isActive {
                        Button("Filter zurücksetzen") { filter = CostFilter() }
                            .buttonStyle(PillButtonStyle())
                            .accessibilityIdentifier("costFilterReset")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
    }

    private func link(_ row: GearCost, names: [UUID: String], partOf: String?) -> some View {
        NavigationLink(value: GearRoute(id: row.gearID)) {
            CostRow(name: names[row.gearID] ?? "", row: row, partOf: partOf)
        }
        .accessibilityIdentifier("costRow.\(names[row.gearID] ?? "")")
    }
}

private struct CostRow: View {
    let name: String
    let row: GearCost
    let partOf: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).font(.body.weight(.semibold))
                Spacer()
                Text(CostText.money(row.grandTotalMinor)).font(.body.weight(.semibold))
            }
            if let partOf { Text("Teil von \(partOf)").font(.footnote).foregroundStyle(Theme.muted) }
            Text(CostText.summary(row)).font(.footnote).foregroundStyle(Theme.muted)
            Text(CostText.perKilometer(row.perKilometer)).font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(.leading, partOf == nil ? 0 : 16)
        .frame(minHeight: 44, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
