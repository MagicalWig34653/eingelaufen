import GearCore
import SwiftData
import SwiftUI

/// Gear list (SPEC S03) as tiles per category: search, archived hidden by default (SPEC 4.2),
/// mounted parts live on the page of their gear.
struct GearListView: View {
    @Binding var showSettings: Bool
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    /// Tiles are derived off the main thread: the limits read the whole ledger.
    @State private var tiles: [GearTile]?
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var search = ""
    @State private var showArchived = false
    @State private var showAddGear = false

    private var visible: [GearTile] {
        (tiles ?? []).filter { showArchived || $0.status != .archived }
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
            } else if tiles == nil {
                StockPlaceholder()
            } else {
                list
                    .overlay { if visible.isEmpty { ContentUnavailableView.search(text: search) } }
                    .searchable(text: $search, prompt: "Ausrüstung suchen")
            }
        }
        .stockValue($tiles, key: 0) { try GearTile.load($0) }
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
        let visible = visible
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("Ausrüstung")
                    .displayFont(31, relativeTo: .largeTitle, maximum: 36)
                    .accessibilityAddTraits(.isHeader)
                ForEach(SportCategory.allCases, id: \.self) { category in
                    let items = visible.filter { $0.category == category }
                    if !items.isEmpty {
                        PageSectionTitle(LocalizedStringKey(DisplayNames.name(for: category)))
                        let wide = items.filter(\.isBike)
                        let small = items.filter { !$0.isBike }
                        ForEach(wide) { tile($0, wide: true) }
                        if !small.isEmpty {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top),
                                                     count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                                ForEach(small) { tile($0, wide: false) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private func tile(_ g: GearTile, wide: Bool) -> some View {
        let category = g.category, status = g.status, art = g.art, standing = g.standing
        let parts = wide ? g.partStandings : []
        let used = usageText(g.usage)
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

/// Everything one tile shows, as plain values.
struct GearTile: Identifiable, Sendable {
    let id: UUID
    let name: String
    let category: SportCategory
    let status: GearStatus
    let isBike: Bool
    let art: GearArt
    let standing: LimitStanding?
    let partStandings: [LimitStanding?]
    let usage: UsageSummary?

    /// Mounted parts live on the page of their gear, so they get no tile.
    static func load(_ context: ModelContext) throws -> [GearTile] {
        let gear = try context.fetch(FetchDescriptor<GearEntity>(sortBy: [SortDescriptor(\.name)]))
        let installations = try context.fetch(FetchDescriptor<InstallationEntity>())
        let reports = try MaintenanceReports.build(
            gear: gear, rules: context.fetch(FetchDescriptor<MaintenanceRuleEntity>()),
            events: context.fetch(FetchDescriptor<MaintenanceEventEntity>()),
            ledger: context.fetch(FetchDescriptor<LedgerEntryEntity>()), installations: installations, now: Date())
        let standings = Dictionary(reports.compactMap(\.standing).map { ($0.gearID, $0) }, uniquingKeysWith: { a, _ in a })
        let open = installations.filter { $0.endedAt == nil }
        let parts = Dictionary(grouping: open, by: \.parentGearID).mapValues { $0.map(\.childGearID) }
        let mounted = Set(open.map(\.childGearID))
        let usage = try Dictionary(context.fetch(FetchDescriptor<GearUsageSummaryEntity>()).map { ($0.gearID, $0.value) },
                                   uniquingKeysWith: { a, _ in a })
        let byID = Dictionary(gear.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return gear.filter { !mounted.contains($0.id) }.map { g in
            let children = parts[g.id] ?? []
            return GearTile(
                id: g.id, name: g.name, category: SportCategory(rawValue: g.categoryRaw) ?? .other,
                status: GearStatus(rawValue: g.statusRaw) ?? .active,
                isBike: !children.isEmpty || (g.categoryRaw == SportCategory.cycling.rawValue && g.subtypeRaw != nil),
                art: GearArt(g, isComponent: false, standing: standings[g.id], parts: children.compactMap { byID[$0] },
                             standings: standings),
                standing: standings[g.id], partStandings: children.map { standings[$0] }, usage: usage[g.id])
        }
    }
}
