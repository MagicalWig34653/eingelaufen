import GearCore
import SwiftUI

/// Summen für das, was gerade in der Liste steht (SPEC 1.2). Fehlt die Distanz, steht das da, nie eine 0.
struct HistorySummarySection: View {
    let summary: HistorySummary
    /// `nil` = kein Filter aktiv.
    let filterDescription: String?
    /// Gefiltert ist ein verbautes Teil: dann stehen Fahrten des Rads darunter, und das braucht einen Satz.
    let isPart: Bool
    /// Period or gear narrow the list; the chips alone are cleared by "Alles".
    let showsReset: Bool
    let reset: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Group {
                    if let filterDescription {
                        Text("Summen für \(filterDescription)")
                    } else {
                        Text("Summen gesamt")
                    }
                }
                .font(.footnote).foregroundStyle(Theme.muted)
                if summary.activities > 0 {
                    let layout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                    layout {
                        total("Distanz", DisplayNames.distance(summary.distanceMeters), id: "historyDistance")
                        total("Dauer", DisplayNames.duration(summary.durationSeconds), id: "historyDuration")
                    }
                }
                // Passt nicht alles in eine Zeile, steht jede Angabe für sich: sonst trennt iOS „Teile-wechsel“.
                ViewThatFits(in: .horizontal) {
                    Text(counts.joined(separator: " · ")).fixedSize()
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(counts, id: \.self) { Text($0) }
                    }
                }
                .font(.subheadline.weight(.semibold))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(counts.joined(separator: " · "))
                .accessibilityIdentifier("historyCounts")
                if isPart && summary.activities > 0 {
                    note("Aktivitäten zählen mit, solange das Teil eingebaut war.")
                }
                if summary.activitiesWithoutDistance > 0 {
                    note("Ohne gemessene Distanz: \(summary.activitiesWithoutDistance) von \(summary.activities) Aktivitäten.")
                }
            }
            if showsReset {
                Button("Filter zurücksetzen", action: reset).buttonStyle(.borderless)
                    .accessibilityIdentifier("historyFilterReset")
            }
        }
    }

    private func total(_ title: LocalizedStringKey, _ value: String, id: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            BigValue(text: value, size: 22)
            Text(title).font(.subheadline).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.muted)
    }

    private var counts: [String] {
        var parts: [String] = []
        if summary.activities > 0 { parts.append(String(localized: "\(summary.activities) Aktivitäten")) }
        if summary.maintenance > 0 { parts.append(String(localized: "\(summary.maintenance) Wartungen")) }
        if summary.partChanges > 0 { parts.append(String(localized: "\(summary.partChanges) Teilewechsel")) }
        return parts
    }
}

/// One row of filter chips for sport and event type; a second tap releases a chip, "Alles" clears the whole filter.
struct HistoryChips: View {
    @Binding var filter: HistoryFilter
    let categories: [SportCategory]
    let types: [HistoryEventType]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                chip(String(localized: "Alles"), id: "all", isOn: filter.category == nil && filter.eventType == nil) {
                    filter = HistoryFilter()
                }
                ForEach(categories, id: \.self) { category in
                    chip(DisplayNames.name(for: category), id: category.rawValue, isOn: filter.category == category) {
                        filter.category = filter.category == category ? nil : category
                    }
                }
                ForEach(types, id: \.self) { type in
                    chip(DisplayNames.name(for: type), id: "\(type)", isOn: filter.eventType == type) {
                        filter.eventType = filter.eventType == type ? nil : type
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ title: String, id: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .foregroundStyle(isOn ? Theme.background : Theme.text)
                .padding(.horizontal, 15)
                .frame(minWidth: 44, minHeight: 44)
                .background(isOn ? Theme.text : Theme.panel, in: Capsule())
        }
        .buttonStyle(.borderless)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("historyChip.\(id)")
    }
}

extension HistoryFilter {
    /// Period and gear are chosen in the filter sheet, sport and event type on the chips.
    var narrowsBySheet: Bool { period != .all || gearID != nil }
}

/// Mark on the left (a print as long as the distance, otherwise a symbol), text on the right; at the largest text
/// sizes the mark would squeeze the words.
struct TimelineRow<Content: View>: View {
    let symbol: String
    var print: TrackPrint?
    var trail = false
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 16) {
            if !typeSize.isAccessibilitySize {
                Group {
                    if let print {
                        TrackPrintView(print: print, trail: trail)
                    } else {
                        Image(systemName: symbol)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 44, height: 44)
                            .background(Theme.panel, in: Circle())
                    }
                }
                .frame(width: 66)
                .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 6)
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
    }
}

/// The print of a run or ride, stamped from one relief picture (`Relief.swift`) onto a single canvas: a view per
/// sole or tread segment made the history open measurably slower.
private struct TrackPrintView: View {
    let print: TrackPrint
    let trail: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale
    @State private var stamp: CGImage?

    private static let sole: CGFloat = 50
    private static let soleStep: CGFloat = 46
    private static let tyre: CGFloat = 48
    /// The middle of the square tyre picture repeats seamlessly (two tread blocks), without its rounded ends.
    private static let segment: CGFloat = tyre * 0.4

    private var request: ReliefRequest {
        let kind: ReliefKind
        let side: CGFloat
        switch print {
        case .footprints: (kind, side) = (trail ? .trailSole : .sole, Self.sole)
        case .tyre: (kind, side) = (.tire, Self.tyre)
        }
        return ReliefRequest(kind: kind, wear: 0, pixels: Int((side * min(2, scale)).rounded()), dark: scheme == .dark)
    }

    private var height: CGFloat {
        switch print {
        case .footprints(let count): Self.sole + CGFloat(count - 1) * Self.soleStep
        case .tyre(let length): (length / Self.segment).rounded() * Self.segment
        }
    }

    var body: some View {
        let image = stamp ?? PrintStamps.images[request]
        Canvas { context, size in
            guard let image else { return }
            let picture = Image(decorative: image, scale: 1)
            switch print {
            case .footprints(let count):
                for step in 0..<count {
                    let left = step.isMultiple(of: 2)
                    var foot = context
                    foot.translateBy(x: size.width / 2 + (left ? 11 : -11), y: Self.sole / 2 + CGFloat(step) * Self.soleStep)
                    foot.scaleBy(x: left ? 1 : -1, y: 1)
                    foot.draw(picture, in: CGRect(x: -Self.sole / 2, y: -Self.sole / 2, width: Self.sole, height: Self.sole))
                }
            case .tyre:
                let strip = CGRect(x: (size.width - Self.tyre) / 2, y: 0, width: Self.tyre, height: size.height)
                context.clip(to: Capsule().path(in: strip))
                for top in stride(from: 0, to: size.height - 1, by: Self.segment) {
                    var tread = context
                    tread.clip(to: Path(CGRect(x: strip.minX, y: top, width: Self.tyre, height: Self.segment)))
                    tread.translateBy(x: size.width / 2, y: top + Self.segment / 2)
                    tread.rotate(by: .degrees(90))
                    tread.draw(picture, in: CGRect(x: -Self.tyre / 2, y: -Self.tyre / 2, width: Self.tyre, height: Self.tyre))
                }
            }
        }
        .frame(width: 66, height: height)
        // The white rubber of a sole would vanish on the paper; a print is darker than the sole.
        .colorMultiply(isFootprint && scheme != .dark ? Theme.muted : .white)
        .task(id: request) { stamp = await PrintStamps.image(request) }
    }

    private var isFootprint: Bool {
        if case .footprints = print { true } else { false }
    }
}

/// One rendered picture per kind and appearance, off the main thread.
@MainActor
private enum PrintStamps {
    static var images: [ReliefRequest: CGImage] = [:]

    static func image(_ request: ReliefRequest) async -> CGImage? {
        if let image = images[request] { return image }
        let image = await Task.detached(priority: .userInitiated) { ReliefRenderer.image(request) }.value
        images[request] = image
        return image
    }
}

extension View {
    /// Timeline rows sit directly on the paper.
    func timelineRows() -> some View { listRowBackground(Color.clear).listRowSeparator(.hidden).listSectionSeparator(.hidden) }
}

/// Wartung oder Teilewechsel in der Timeline; öffnet den Gegenstand.
struct MaintenanceHistoryRow: View {
    let event: MaintenanceEvent
    let title: String
    let gearName: String?

    var body: some View {
        NavigationLink(value: GearRoute(id: event.gearID)) {
            TimelineRow(symbol: HistoryEntry.maintenance(event).type == .partChange ? "arrow.triangle.2.circlepath" : "wrench.and.screwdriver") {
                Text(title).font(.body.weight(.semibold))
                if let gearName { Text(gearName).font(.subheadline).foregroundStyle(Theme.muted) }
                if let details { Text(details).font(.subheadline).foregroundStyle(Theme.muted) }
                Text(event.performedAt.formatted(date: .abbreviated, time: .shortened)).font(.subheadline).foregroundStyle(Theme.muted)
            }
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

/// Period and gear (SPEC S06); sport and event type are the chips above the timeline. Changes apply at once.
struct HistoryFilterSheet: View {
    @Binding var filter: HistoryFilter
    let gear: [GearEntity]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Zeitraum", selection: $filter.period) {
                        ForEach(HistoryPeriod.allCases, id: \.self) { Text(DisplayNames.name(for: $0)).tag($0) }
                    }
                    .wrappingPicker()
                    .accessibilityIdentifier("filterPeriod")
                    Picker("Ausrüstung", selection: $filter.gearID) {
                        Text("Alle Ausrüstung").tag(UUID?.none)
                        ForEach(gear, id: \.id) { Text(label(for: $0.value)).tag(Optional($0.id)) }
                    }
                    .wrappingPicker()
                    .accessibilityIdentifier("filterGear")
                    if filter.isActive {
                        Button("Filter zurücksetzen") { filter = HistoryFilter() }.accessibilityIdentifier("filterResetSheet")
                    }
                }
                .panelRows()
            }
            .paperList()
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
