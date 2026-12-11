import GearCore
import SwiftUI

/// Summen für das, was gerade in der Liste steht (SPEC 1.2). Fehlt die Distanz, steht das da, nie eine 0.
struct HistorySummarySection: View {
    let summary: HistorySummary
    /// `nil` = kein Filter aktiv.
    let filterDescription: String?
    /// Gefiltert ist ein verbautes Teil: dann stehen Fahrten des Rads darunter, und das braucht einen Satz.
    let isPart: Bool
    let reset: () -> Void

    var body: some View {
        Section {
            // Passt nicht alles in eine Zeile, steht jede Angabe für sich: sonst trennt iOS „Teile-wechsel“.
            ViewThatFits(in: .horizontal) {
                Text(counts.joined(separator: " · ")).fixedSize()
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(counts, id: \.self) { Text($0) }
                }
            }
            .font(.body.weight(.semibold))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(counts.joined(separator: " · "))
            .accessibilityIdentifier("historyCounts")
            if summary.activities > 0 {
                LabeledContent("Distanz", value: DisplayNames.distance(summary.distanceMeters))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("historyDistance")
                LabeledContent("Dauer", value: DisplayNames.duration(summary.durationSeconds))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("historyDuration")
            }
            if filterDescription != nil {
                Button("Filter zurücksetzen", action: reset).accessibilityIdentifier("historyFilterReset")
            }
        } header: {
            if let filterDescription {
                Text("Summen für \(filterDescription)")
            } else {
                Text("Summen gesamt")
            }
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if isPart && summary.activities > 0 {
                    Text("Aktivitäten zählen mit, solange das Teil eingebaut war.")
                }
                if summary.activitiesWithoutDistance > 0 {
                    Text("Ohne gemessene Distanz: \(summary.activitiesWithoutDistance) von \(summary.activities) Aktivitäten.")
                }
            }
        }
    }

    private var counts: [String] {
        var parts: [String] = []
        if summary.activities > 0 { parts.append(String(localized: "\(summary.activities) Aktivitäten")) }
        if summary.maintenance > 0 { parts.append(String(localized: "\(summary.maintenance) Wartungen")) }
        if summary.partChanges > 0 { parts.append(String(localized: "\(summary.partChanges) Teilewechsel")) }
        return parts
    }
}

/// Wartung oder Teilewechsel in der Timeline; öffnet den Gegenstand.
struct MaintenanceHistoryRow: View {
    let event: MaintenanceEvent
    let title: String
    let gearName: String?

    var body: some View {
        NavigationLink(value: GearRoute(id: event.gearID)) {
            HStack(spacing: 12) {
                SymbolBadge(systemName: HistoryEntry.maintenance(event).type == .partChange ? "arrow.triangle.2.circlepath" : "wrench.and.screwdriver")
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.semibold))
                    Text(event.performedAt.formatted(date: .abbreviated, time: .shortened)).font(.footnote).foregroundStyle(.secondary)
                    if let details { Text(details).font(.footnote).foregroundStyle(.secondary) }
                    if let gearName { Text(gearName).font(.footnote).foregroundStyle(.secondary) }
                }
            }
            .frame(minHeight: 48)
            .accessibilityElement(children: .combine)
        }
        .accessibilityIdentifier("maintenanceRow.\(event.kind.rawValue)")
    }

    private var details: String? {
        let parts = [event.measurement.map { String(localized: "Messwert \(DisplayNames.number($0))") },
                     event.costMinor.map { DisplayNames.cost(minor: $0) },
                     event.notes].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// Die vier Filter aus SPEC S06. Änderungen wirken sofort.
struct HistoryFilterSheet: View {
    @Binding var filter: HistoryFilter
    let categories: [SportCategory]
    let gear: [GearEntity]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Picker("Sportart", selection: $filter.category) {
                    Text("Alle Sportarten").tag(SportCategory?.none)
                    ForEach(categories, id: \.self) { Text(DisplayNames.name(for: $0)).tag(Optional($0)) }
                }
                .accessibilityIdentifier("filterSport")
                Picker("Zeitraum", selection: $filter.period) {
                    ForEach(HistoryPeriod.allCases, id: \.self) { Text(DisplayNames.name(for: $0)).tag($0) }
                }
                .accessibilityIdentifier("filterPeriod")
                Picker("Ausrüstung", selection: $filter.gearID) {
                    Text("Alle Ausrüstung").tag(UUID?.none)
                    ForEach(gear, id: \.id) { Text(label(for: $0.value)).tag(Optional($0.id)) }
                }
                .accessibilityIdentifier("filterGear")
                Picker("Ereignistyp", selection: $filter.eventType) {
                    Text("Alle Ereignisse").tag(HistoryEventType?.none)
                    ForEach(HistoryEventType.allCases, id: \.self) { Text(DisplayNames.name(for: $0)).tag(Optional($0)) }
                }
                .accessibilityIdentifier("filterType")
                if filter.isActive {
                    Button("Filter zurücksetzen") { filter = HistoryFilter() }.accessibilityIdentifier("filterResetSheet")
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }.accessibilityIdentifier("filterDone")
                }
            }
        }
    }

    /// Ausgemusterte oder eingelagerte Teile tragen den Status, sonst wären zwei „Kette“ nicht zu unterscheiden.
    private func label(for item: GearItem) -> String {
        item.status == .active ? item.name : "\(item.name) (\(DisplayNames.name(for: item.status)))"
    }
}

extension DisplayNames {
    /// Ein Teilewechsel nennt das Teil. Ohne bekannte Montage (Teil gelöscht) bleibt die allgemeine Bezeichnung.
    static func title(for kind: MaintenanceKind, parts: PartChange?, gearNames: [UUID: String]) -> String {
        let old = parts?.removed.flatMap { gearNames[$0] }
        let new = parts?.installed.flatMap { gearNames[$0] }
        switch kind {
        case .partInstalled:
            if let new { return String(localized: "\(new) eingebaut") }
        case .partRemoved:
            if let old { return String(localized: "\(old) ausgebaut") }
        case .partReplaced:
            // „Ersetzen“ schlägt den alten Namen vor; „Kette ersetzt durch Kette“ sagt nichts.
            if let new, new != old { return String(localized: "\(old ?? String(localized: "Teil")) ersetzt durch \(new)") }
            if let old { return String(localized: "\(old) ersetzt") }
        case .cleaned, .lubricated, .inspected, .wearMeasured, .repaired, .custom:
            break
        }
        return name(for: kind)
    }

    static func name(for period: HistoryPeriod) -> String {
        switch period {
        case .all: String(localized: "Gesamter Zeitraum")
        case .last7Days: String(localized: "Letzte 7 Tage")
        case .last30Days: String(localized: "Letzte 30 Tage")
        case .last12Months: String(localized: "Letzte 12 Monate")
        case .thisYear: String(localized: "Dieses Jahr")
        }
    }

    static func name(for type: HistoryEventType) -> String {
        switch type {
        case .activity: String(localized: "Aktivitäten")
        case .maintenance: String(localized: "Wartungen")
        case .partChange: String(localized: "Teilewechsel")
        }
    }
}
