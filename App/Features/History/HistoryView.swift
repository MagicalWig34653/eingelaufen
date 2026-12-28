import GearCore
import SwiftData
import SwiftUI

/// Verlauf (SPEC S06): Aktivitäten, Wartungen und Teilewechsel als eine Timeline, neueste zuerst, mit Filtern und Summen.
/// Auswahl und Summen rechnet `HistoryQuery` im Kern.
struct HistoryView: View {
    @Binding var showSettings: Bool
    @Query private var gear: [GearEntity]
    @State private var filter = HistoryFilter()
    @State private var data: HistoryData?
    @State private var showFilter = false
    @State private var showAddActivity = false

    private var isEmpty: Bool { data?.isEmpty ?? true }

    var body: some View {
        Group {
            if let data {
                if data.isEmpty {
                    ContentUnavailableView {
                        Label("Noch keine Aktivitäten", systemImage: "clock.arrow.circlepath")
                    } description: {
                        Text("Trage eine Aktivität ein oder verbinde Apple Health in den Einstellungen, damit deine Ausrüstung mitzählt.")
                            .foregroundStyle(Theme.muted)
                    } actions: {
                        Button("Aktivität eintragen") { showAddActivity = true }.buttonStyle(PillButtonStyle())
                            .accessibilityIdentifier("historyAdd")
                    }
                } else {
                    HistoryTimeline(data: data, categories: categories, filter: $filter, showFilter: $showFilter)
                }
            } else {
                StockPlaceholder()
            }
        }
        .stockValue($data, key: filter) { [filter] context in try HistoryData.load(context, filter: filter) }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .headlineInContent()
        .toolbar {
            SettingsToolbarButton(showSettings: $showSettings)
            if !isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showFilter = true } label: {
                        Image(systemName: filter.narrowsBySheet ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel(filter.narrowsBySheet ? "Filter (aktiv)" : "Filter")
                    .accessibilityIdentifier("historyFilter")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAddActivity = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Aktivität eintragen")
                    .accessibilityIdentifier("historyAddButton")
            }
        }
        // Gelöschte Ausrüstung kann nicht Filter bleiben: der Leerzustand hätte nicht einmal einen Namen dafür.
        .onChange(of: gear.count) {
            if let id = filter.gearID, !gear.contains(where: { $0.id == id }) { filter.gearID = nil }
        }
        .sheet(isPresented: $showAddActivity) { ManualActivityView(preselectedGearID: nil) }
        .sheet(isPresented: $showFilter) {
            HistoryFilterSheet(filter: $filter, gear: gear.sorted { $0.name < $1.name })
        }
    }

    /// Nur Sportarten, zu denen es etwas im Verlauf gibt (plus die gerade gewählte).
    private var categories: [SportCategory] {
        var found = data?.categories ?? []
        if let selected = filter.category { found.insert(selected) }
        return SportCategory.allCases.filter(found.contains)
    }
}

/// Everything the history shows, computed off the main thread.
struct HistoryData: Sendable {
    var filter: HistoryFilter
    var result: HistoryResult
    var isEmpty: Bool
    var categories: Set<SportCategory>
    var gearNames: [UUID: String]
    /// Parts are gear that has ever been mounted somewhere.
    var parts: Set<UUID>
    /// Event types that exist at all, so no chip leads to a certain dead end.
    var types: Set<HistoryEventType>
    var names: ActivityGearNames

    static func load(_ context: ModelContext, filter: HistoryFilter) throws -> HistoryData {
        let activities = try context.fetch(FetchDescriptor<ActivityEntity>(predicate: #Predicate { $0.deletedAt == nil }))
        let records = activities.map { a in
            let start = a.startAt
            return ActivityRecord(id: a.id, sportType: SportType(rawValue: a.sportTypeRaw), startAt: start, endAt: start,
                                  distanceMeters: a.distanceMeters, durationSeconds: a.durationSeconds)
        }
        let maintenance = try context.fetch(FetchDescriptor<MaintenanceEventEntity>()).map(\.value)
        let gear = try context.fetch(FetchDescriptor<GearEntity>())
        let items = gear.map(\.value)
        let installations = try context.fetch(FetchDescriptor<InstallationEntity>()).map(\.value)
        // Only the equipment filter reads the ledger.
        var ledger: [UsageLedgerEntry] = []
        if let gearID = filter.gearID {
            ledger = try context.fetch(FetchDescriptor<LedgerEntryEntity>(predicate: #Predicate { $0.gearID == gearID })).map(\.value)
        }
        let result = HistoryQuery.run(filter, activities: records, maintenance: maintenance, gear: items,
                                      installations: installations, ledger: ledger, now: Date(), calendar: .current)
        var categories = Set(Set(records.map(\.sportType)).map { SportCatalog.category(for: $0) })
        let serviced = Set(maintenance.map(\.gearID))
        categories.formUnion(items.filter { serviced.contains($0.id) }.map(\.category))
        var types = Set(maintenance.map { event in
            [.partInstalled, .partRemoved, .partReplaced].contains(event.kind) ? HistoryEventType.partChange : .maintenance
        })
        if !records.isEmpty { types.insert(.activity) }
        return HistoryData(filter: filter, result: result, isEmpty: records.isEmpty && maintenance.isEmpty, categories: categories,
                           gearNames: Dictionary(items.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first }),
                           parts: Set(installations.map(\.childGearID)),
                           types: types,
                           names: ActivityGearNames(assignments: try context.fetch(FetchDescriptor<AssignmentEntity>()),
                                                    pendings: try context.fetch(FetchDescriptor<PendingEntity>()), gear: gear))
    }
}

private struct HistoryTimeline: View {
    let data: HistoryData
    let categories: [SportCategory]
    @Binding var filter: HistoryFilter
    @Binding var showFilter: Bool
    /// Rows in the list; more follow when scrolling to the end. Thousands at once stall the screen.
    @State private var limit = Self.page
    private static let page = 100

    var body: some View {
        let result = data.result, gearNames = data.gearNames
        List {
            Section {
                ScreenHeadline(text: "Verlauf")
                HistoryChips(filter: $filter, categories: categories, types: types)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }
            .timelineRows()
            if result.entries.isEmpty {
                Section {
                    ContentUnavailableView {
                        Label("Keine Treffer", systemImage: "line.3.horizontal.decrease.circle")
                    } description: {
                        Text("Für „\(filterDescription)“ gibt es nichts im Verlauf.")
                            .foregroundStyle(Theme.muted)
                    } actions: {
                        Button("Filter zurücksetzen") { filter = HistoryFilter() }.buttonStyle(PillButtonStyle())
                            .accessibilityIdentifier("historyEmptyReset")
                        if filter.narrowsBySheet {
                            Button("Filter ändern") { showFilter = true }.buttonStyle(.borderless)
                                .accessibilityIdentifier("historyEmptyChange")
                        }
                    }
                }
                .timelineRows()
            } else {
                HistorySummarySection(summary: result.summary, filterDescription: data.filter.isActive ? filterDescription : nil,
                                      isPart: data.filter.gearID.map(data.parts.contains) ?? false,
                                      showsReset: filter.narrowsBySheet) {
                    filter = HistoryFilter()
                }
                .timelineRows()
                Section {
                    ForEach(result.entries.prefix(limit)) { entry in
                        // Genau eine Ansicht je Eintrag: bei einem `switch` direkt im `ForEach` baut die Liste alle Zeilen auf.
                        VStack(alignment: .leading, spacing: 0) {
                            switch entry {
                            case .activity(let a):
                                HistoryActivityRow(activity: a, gearNames: data.names.text(for: a.id))
                            case .maintenance(let m):
                                MaintenanceHistoryRow(event: m, title: DisplayNames.title(for: m.kind, parts: result.parts[m.id],
                                                                                          gearNames: gearNames),
                                                      gearName: gearNames[m.gearID])
                            }
                        }
                    }
                    if result.entries.count > limit {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 44)
                            .onAppear { limit += Self.page }
                            // New per step: if the row stays visible it loads the next one.
                            .id(limit)
                    }
                }
                .timelineRows()
            }
        }
        .listStyle(.plain)
        .paperList()
        .accessibilityIdentifier("historyList")
        .onChange(of: data.filter) { limit = Self.page }
    }

    /// Event types that exist at all (plus the chosen one).
    private var types: [HistoryEventType] {
        var found = data.types
        if let selected = filter.eventType { found.insert(selected) }
        return HistoryEventType.allCases.filter(found.contains)
    }

    private var filterDescription: String {
        let filter = data.filter
        return [filter.category.map { DisplayNames.name(for: $0) },
                filter.period == .all ? nil : DisplayNames.name(for: filter.period),
                filter.gearID.flatMap { data.gearNames[$0] },
                filter.eventType.map { DisplayNames.name(for: $0) }]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

struct ActivityRow: View {
    let activity: ActivityRecord
    /// Zeile „Ausrüstung“ (nur im Verlauf). Kommt von außen: eigene Abfragen je Zeile hielten den Verlauf auf (Karte 91BB6798).
    var gearNames: String?
    /// Im Verlauf öffnet die Zeile die Aktivität (Korrektur der Ausrüstung, SPEC 6.3).
    var linked = false

    private var category: SportCategory { SportCatalog.category(for: activity.sportType) }

    var body: some View {
        if linked {
            NavigationLink(value: ActivityRoute(id: activity.id)) { content }
                .accessibilityIdentifier("activityRow.\(gearNames ?? "")")
        } else {
            content
        }
    }

    private var content: some View {
        HStack(spacing: 12) {
            SymbolBadge(systemName: DisplayNames.symbol(for: category))
            VStack(alignment: .leading, spacing: 2) {
                Text(DisplayNames.name(for: category)).font(.body.weight(.semibold))
                Text(activity.startAt.formatted(date: .abbreviated, time: .shortened)).font(.footnote).foregroundStyle(Theme.muted)
                Text("\(DisplayNames.durationText(activity.durationSeconds)) · \(DisplayNames.distance(activity.distanceMeters.map { .measured($0, isComplete: true) } ?? .noData))")
                    .font(.footnote).foregroundStyle(Theme.muted)
                if let gearNames { Text(gearNames).font(.footnote).foregroundStyle(Theme.muted) }
            }
        }
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
    }
}

/// An activity in the timeline: distance large, then sport, gear and time. Opens the activity (SPEC 6.3).
private struct HistoryActivityRow: View {
    let activity: ActivityRecord
    let gearNames: String

    private var category: SportCategory { SportCatalog.category(for: activity.sportType) }

    var body: some View {
        NavigationLink(value: ActivityRoute(id: activity.id)) {
            TimelineRow(symbol: DisplayNames.symbol(for: category),
                        print: TrackPrint.of(category, distanceMeters: activity.distanceMeters),
                        trail: category == .walkingHiking) {
                BigValue(text: DisplayNames.distance(activity.distanceMeters.map { .measured($0, isComplete: true) } ?? .noData),
                         size: 23)
                Text("\(DisplayNames.name(for: category)), \(DisplayNames.durationText(activity.durationSeconds))")
                    .font(.body.weight(.semibold))
                Text(gearNames).font(.subheadline).foregroundStyle(Theme.muted)
                Text(activity.startAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
        }
        .accessibilityIdentifier("activityRow.\(gearNames)")
    }
}

/// Ausrüstungsnamen je Aktivität, einmal je Aufbau des Verlaufs aus allen Zuordnungen gebildet.
struct ActivityGearNames: Sendable {
    private var gearIDs: [UUID: Set<UUID>] = [:]
    private var open = Set<UUID>()
    private var sorted: [(id: UUID, name: String)]

    init(assignments: [AssignmentEntity], pendings: [PendingEntity], gear: [GearEntity]) {
        for a in assignments { gearIDs[a.activityID, default: []].insert(a.gearID) }
        for p in pendings where !p.inboxState.isFinal { open.insert(p.activityID) }
        sorted = gear.map { (id: $0.id, name: $0.name) }.sorted { $0.name < $1.name }
    }

    func text(for activityID: UUID) -> String {
        let ids = gearIDs[activityID] ?? []
        let names = ids.isEmpty ? [] : sorted.filter { ids.contains($0.id) }.map(\.name)
        if names.isEmpty { return open.contains(activityID) ? "Zuordnung offen" : "Ohne Ausrüstung" }
        return names.joined(separator: ", ")
    }
}

/// Aktivität öffnen und Ausrüstung korrigieren (SPEC S06, 6.3, US-07): Nutzung des alten Teils sinkt, die des neuen steigt.
struct ActivityDetailView: View {
    let activityID: UUID
    @Environment(AppModel.self) private var model
    @Query private var activities: [ActivityEntity]
    @Query private var assignments: [AssignmentEntity]
    @Query private var pendings: [PendingEntity]
    @Query private var gear: [GearEntity]
    @State private var showChange = false
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss

    init(activityID: UUID) {
        self.activityID = activityID
        _activities = Query(filter: #Predicate { $0.id == activityID })
        _assignments = Query(filter: #Predicate { $0.activityID == activityID })
        _pendings = Query(filter: #Predicate { $0.activityID == activityID })
    }

    private var assigned: [GearEntity] {
        let ids = Set(assignments.filter { $0.segmentID == nil }.map(\.gearID))
        return gear.filter { ids.contains($0.id) }.sorted { $0.name < $1.name }
    }
    private var hasOpenEntry: Bool { InboxEntries.count(pendings: pendings, activities: activities) > 0 }

    var body: some View {
        Group {
            if let activity = activities.first, activity.deletedAt == nil {
                List {
                    Section("Aktivität") {
                        let category = SportCatalog.category(for: SportType(rawValue: activity.sportTypeRaw))
                        LabeledContent("Sportart", value: DisplayNames.name(for: category))
                        LabeledContent("Beginn", value: activity.startAt.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent("Dauer", value: DisplayNames.durationText(activity.durationSeconds))
                        LabeledContent("Distanz", value: DisplayNames.distance(activity.distanceMeters.map { .measured($0, isComplete: true) } ?? .noData))
                    }
                    .panelRows()
                    Section {
                        Text(assigned.isEmpty ? (hasOpenEntry ? "Zuordnung offen" : "Ohne Ausrüstung") : assigned.map(\.name).joined(separator: ", "))
                            .accessibilityIdentifier("activityGearList")
                        Button("Ausrüstung ändern", systemImage: "pencil") { showChange = true }
                            .accessibilityIdentifier("changeGear")
                    } header: {
                        Text("Ausrüstung")
                    } footer: {
                        Text("Eine Änderung gilt rückwirkend: die Nutzung des alten Teils sinkt, die des neuen steigt.")
                            .foregroundStyle(Theme.muted)
                    }
                    .panelRows()
                    Section {
                        Button("Aktivität löschen", systemImage: "trash", role: .destructive) { confirmDelete = true }
                            .accessibilityIdentifier("activityDelete")
                            .confirmationDialog("Aktivität löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                                Button("Löschen", role: .destructive) {
                                    Task { if await model.run(.deleteActivity(activity.id)) != nil { dismiss() } }
                                }
                                .accessibilityIdentifier("confirmDeleteActivity")
                                Button("Abbrechen", role: .cancel) {}
                            } message: {
                                Text(activity.sourceRaw == ActivitySource.healthKit.rawValue
                                     ? "Die Aktivität zählt nicht mehr für deine Ausrüstung. In Apple Health bleibt sie erhalten."
                                     : "Die Aktivität wird endgültig gelöscht und zählt nicht mehr für deine Ausrüstung.")
                            }
                    }
                    .panelRows()
                }
                .paperList()
                .sheet(isPresented: $showChange) {
                    AssignSheet(activity: activity, initial: Set(assigned.map(\.id)), showsRemember: false, allowsEmpty: true) { ids, _ in
                        await model.run(.setActivityGear(activity: activity.id, gear: ids)) != nil
                    }
                }
            } else {
                ContentUnavailableView("Aktivität nicht gefunden", systemImage: "questionmark.circle")
            }
        }
        .navigationTitle("Aktivität")
        .navigationBarTitleDisplayMode(.inline)
    }
}
