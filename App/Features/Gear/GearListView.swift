import GearCore
import SwiftData
import SwiftUI

/// Gear list (SPEC S03) as tiles per category: search, archived hidden by default (SPEC 4.2),
/// mounted parts live on the page of their gear.
struct GearListView: View {
    @Binding var showSettings: Bool
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    @Query(filter: #Predicate<InstallationEntity> { $0.endedAt == nil }) private var openInstallations: [InstallationEntity]
    @Query private var installations: [InstallationEntity]
    @Query private var summaries: [GearUsageSummaryEntity]
    @Query private var rules: [MaintenanceRuleEntity]
    @Query private var events: [MaintenanceEventEntity]
    @Query private var ledger: [LedgerEntryEntity]
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var search = ""
    @State private var showArchived = false
    @State private var showAddGear = false

    private var visible: [GearEntity] {
        let mountedChildren = Set(openInstallations.map(\.childGearID))
        return gear.filter { !mountedChildren.contains($0.id) }
            .filter { showArchived || $0.statusRaw != GearStatus.archived.rawValue }
            .filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        Group {
            if gear.isEmpty {
                ContentUnavailableView {
                    Label("Noch keine Ausrüstung", systemImage: "figure.outdoor.cycle")
                } description: {
                    Text("Lege dein erstes Ausrüstungsteil an.")
                        .foregroundStyle(Theme.muted)
                } actions: {
                    Button("Ausrüstung hinzufügen") { showAddGear = true }.buttonStyle(PillButtonStyle())
                        .accessibilityIdentifier("gearListAdd")
                }
            } else {
                list
                    .overlay { if visible.isEmpty { ContentUnavailableView.search(text: search) } }
                    .searchable(text: $search, prompt: "Ausrüstung suchen")
            }
        }
        .trackPage(title: String(localized: "Ausrüstung"))
        .toolbar {
            SettingsToolbarButton(showSettings: $showSettings)
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Toggle("Archivierte anzeigen", isOn: $showArchived).accessibilityIdentifier("toggleArchived")
                } label: { Image(systemName: "line.3.horizontal.decrease.circle") }
                    .accessibilityLabel("Filter")
                    .accessibilityIdentifier("gearFilter")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAddGear = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Ausrüstung hinzufügen")
                    .accessibilityIdentifier("gearAddButton")
            }
        }
        .sheet(isPresented: $showAddGear) { AddGearView() }
    }

    private var list: some View {
        // Derived once per build, on the main thread over the whole stock.
        let visible = visible
        let reports = MaintenanceReports.build(gear: gear, rules: rules, events: events, ledger: ledger,
                                               installations: installations, now: Date())
        let standings = Dictionary(reports.compactMap(\.standing).map { ($0.gearID, $0) }, uniquingKeysWith: { a, _ in a })
        let parts = Dictionary(grouping: openInstallations, by: \.parentGearID).mapValues { $0.map(\.childGearID) }
        let usage = Dictionary(summaries.map { ($0.gearID, $0.value) }, uniquingKeysWith: { a, _ in a })
        let byID = Dictionary(gear.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let art = { (g: GearEntity) in
            GearArt(g, isComponent: false, standing: standings[g.id], parts: (parts[g.id] ?? []).compactMap { byID[$0] },
                    standings: standings)
        }
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("Ausrüstung")
                    .displayFont(31, relativeTo: .largeTitle, maximum: 36)
                    .accessibilityAddTraits(.isHeader)
                ForEach(SportCategory.allCases, id: \.self) { category in
                    let items = visible.filter { $0.categoryRaw == category.rawValue }
                    if !items.isEmpty {
                        PageSectionTitle(LocalizedStringKey(DisplayNames.name(for: category)))
                        let wide = items.filter { isBike($0, parts: parts) }
                        let small = items.filter { !isBike($0, parts: parts) }
                        ForEach(wide, id: \.id) { g in
                            tile(g, wide: true, art: art(g), standing: standings[g.id], usage: usage[g.id],
                                 parts: (parts[g.id] ?? []).map { standings[$0] })
                        }
                        if !small.isEmpty {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top),
                                                     count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                                ForEach(small, id: \.id) { g in
                                    tile(g, wide: false, art: art(g), standing: standings[g.id], usage: usage[g.id], parts: [])
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private func isBike(_ gear: GearEntity, parts: [UUID: [UUID]]) -> Bool {
        parts[gear.id] != nil || (gear.categoryRaw == SportCategory.cycling.rawValue && gear.subtypeRaw != nil)
    }

    private func tile(_ g: GearEntity, wide: Bool, art: GearArt, standing: LimitStanding?, usage: UsageSummary?,
                      parts: [LimitStanding?]) -> some View {
        let category = SportCategory(rawValue: g.categoryRaw) ?? .other
        let status = GearStatus(rawValue: g.statusRaw) ?? .active
        let used = usageText(usage)
        // A bike without its own limit speaks through its parts.
        let line = wide && standing == nil ? LimitTexts.parts(parts)
            : standing.map(LimitTexts.status) ?? String(localized: "Nicht beurteilbar")
        let urgent = (standing?.state ?? .unknown) >= .dueSoon || (wide && parts.contains { ($0?.state ?? .unknown) >= .dueSoon })
        let note = status == .active ? nil : DisplayNames.name(for: status)
        return NavigationLink(value: GearRoute(id: g.id)) {
            VStack(alignment: .leading, spacing: 2) {
                GearPicture(kind: art.kind, category: category, ratio: art.ratio,
                            side: wide ? 150 : 96)
                    .frame(maxWidth: .infinity)
                // The wide bike tile carries its distance on the right, beside the name.
                if wide && !typeSize.isAccessibilitySize {
                    HStack(alignment: .firstTextBaseline) {
                        Text(g.name).font(.body.weight(.semibold))
                        Spacer(minLength: 8)
                        Text(used).font(.subheadline).foregroundStyle(Theme.muted)
                    }
                } else {
                    Text(g.name).font(.body.weight(.semibold))
                    Text(used).font(.subheadline).foregroundStyle(Theme.muted)
                }
                if let standing { TrackLane(ratio: standing.ratio, state: standing.state, height: 12) }
                Text(line)
                    .font(.subheadline.weight(urgent ? .semibold : .regular))
                    .foregroundStyle(urgent ? Theme.errorText : Theme.muted)
                if let note { Text(note).font(.footnote).foregroundStyle(Theme.muted) }
            }
            .multilineTextAlignment(.leading)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: Theme.cardRadius))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel([g.name, used, line, note].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("gear.\(g.name)")
    }

    /// Recorded use only: no invented zero (T-09).
    private func usageText(_ s: UsageSummary?) -> String {
        guard let s, s.uses > 0 else { return String(localized: "Noch nicht verwendet") }
        if case .noData = s.distanceMeters { return s.uses == 1 ? "1 Nutzung" : "\(s.uses) Nutzungen" }
        return DisplayNames.distance(s.distanceMeters)
    }
}
