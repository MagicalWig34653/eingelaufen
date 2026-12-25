import GearCore
import SwiftData
import SwiftUI

/// Verlauf (SPEC S06): Aktivitäten, Wartungen und Teilewechsel als eine Timeline, neueste zuerst, mit Filtern und Summen.
/// Auswahl und Summen rechnet `HistoryQuery` im Kern.
struct HistoryView: View {
    @Binding var showSettings: Bool
    @Query(filter: #Predicate<ActivityEntity> { $0.deletedAt == nil }, sort: \.startAt, order: .reverse)
    private var activities: [ActivityEntity]
    @Query private var maintenance: [MaintenanceEventEntity]
    @Query private var assignments: [AssignmentEntity]
    @Query private var pendings: [PendingEntity]
    @Query private var gear: [GearEntity]
    @Query private var installations: [InstallationEntity]
    @State private var filter = HistoryFilter()
    @State private var showFilter = false
    @State private var showAddActivity = false

    private var isEmpty: Bool { activities.isEmpty && maintenance.isEmpty }

    var body: some View {
        Group {
            if isEmpty {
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
                HistoryTimeline(filter: $filter, showFilter: $showFilter, categories: categories, activities: activities,
                                maintenance: maintenance, gear: gear, installations: installations,
                                names: ActivityGearNames(assignments: assignments, pendings: pendings, gear: gear))
            }
        }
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
        var found = Set(Set(activities.map(\.sportTypeRaw)).map { SportCatalog.category(for: SportType(rawValue: $0)) })
        let serviced = Set(maintenance.map(\.gearID))
        found.formUnion(gear.filter { serviced.contains($0.id) }.map(\.value.category))
        if let selected = filter.category { found.insert(selected) }
        return SportCategory.allCases.filter(found.contains)
    }
}

/// Eigene Ansicht, damit das Ledger nur für den gewählten Gegenstand gelesen wird.
private struct HistoryTimeline: View {
    @Binding var filter: HistoryFilter
    @Binding var showFilter: Bool
    let categories: [SportCategory]
    let activities: [ActivityEntity]
    let maintenance: [MaintenanceEventEntity]
    let gear: [GearEntity]
    let installations: [InstallationEntity]
    let names: ActivityGearNames
    @Query private var ledger: [LedgerEntryEntity]

    init(filter: Binding<HistoryFilter>, showFilter: Binding<Bool>, categories: [SportCategory], activities: [ActivityEntity],
         maintenance: [MaintenanceEventEntity], gear: [GearEntity], installations: [InstallationEntity],
         names: ActivityGearNames) {
        _filter = filter
        _showFilter = showFilter
        self.categories = categories
        self.activities = activities
        self.maintenance = maintenance
        self.gear = gear
        self.installations = installations
        self.names = names
        // Ohne Ausrüstungsfilter braucht der Verlauf kein Ledger: eine ID, die es nicht gibt, liefert nichts.
        let gearID = filter.wrappedValue.gearID ?? UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
        _ledger = Query(filter: #Predicate<LedgerEntryEntity> { $0.gearID == gearID })
    }

    var body: some View {
        let gearItems = gear.map(\.value)
        let (records, byID) = readActivities()
        let result = HistoryQuery.run(filter, activities: records, maintenance: maintenance.map(\.value),
                                      gear: gearItems, installations: installations.map(\.value),
                                      ledger: ledger.map(\.value), now: Date(), calendar: .current)
        let gearNames = Dictionary(gearItems.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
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
                HistorySummarySection(summary: result.summary, filterDescription: filter.isActive ? filterDescription : nil,
                                      isPart: filter.gearID.map { id in installations.contains { $0.childGearID == id } } ?? false,
                                      showsReset: filter.narrowsBySheet) {
                    filter = HistoryFilter()
                }
                .timelineRows()
                Section {
                    ForEach(result.entries) { entry in
                        // Genau eine Ansicht je Eintrag: bei einem `switch` direkt im `ForEach` baut die Liste alle Zeilen auf.
                        VStack(alignment: .leading, spacing: 0) {
                            switch entry {
                            case .activity(let a):
                                if let activity = byID[a.id] {
                                    HistoryActivityRow(activity: activity, gearNames: names.text(for: a.id))
                                }
                            case .maintenance(let m):
                                MaintenanceHistoryRow(event: m, title: DisplayNames.title(for: m.kind, parts: result.parts[m.id],
                                                                                          gearNames: gearNames),
                                                      gearName: gearNames[m.gearID])
                            }
                        }
                    }
                }
                .timelineRows()
            }
        }
        .listStyle(.plain)
        .paperList()
        .accessibilityIdentifier("historyList")
    }

    /// Event types that exist at all (plus the chosen one), so no chip leads to a certain dead end.
    private var types: [HistoryEventType] {
        var found = Set(maintenance.map { event in
            [.partInstalled, .partRemoved, .partReplaced].contains(MaintenanceKind(rawValue: event.kindRaw))
                ? HistoryEventType.partChange : .maintenance
        })
        if !activities.isEmpty { found.insert(.activity) }
        if let selected = filter.eventType { found.insert(selected) }
        return HistoryEventType.allCases.filter(found.contains)
    }

    /// Ein Durchgang über die Aktivitäten, nur die gerechneten Felder: jeder Zugriff auf ein SwiftData-Feld kostet,
    /// und alle Felder von 1.500 Aktivitäten hielten das Öffnen auf (`ResponsivenessUITests`).
    private func readActivities() -> ([ActivityRecord], [UUID: ActivityEntity]) {
        var records: [ActivityRecord] = []
        var byID = [UUID: ActivityEntity](minimumCapacity: activities.count)
        records.reserveCapacity(activities.count)
        for a in activities {
            let id = a.id, start = a.startAt
            byID[id] = a
            records.append(ActivityRecord(id: id, sportType: SportType(rawValue: a.sportTypeRaw), startAt: start, endAt: start,
                                          distanceMeters: a.distanceMeters, durationSeconds: a.durationSeconds))
        }
        return (records, byID)
    }

    private var filterDescription: String {
        [filter.category.map { DisplayNames.name(for: $0) },
         filter.period == .all ? nil : DisplayNames.name(for: filter.period),
         filter.gearID.flatMap { id in gear.first { $0.id == id }?.name },
         filter.eventType.map { DisplayNames.name(for: $0) }]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

struct ActivityRow: View {
    let activity: ActivityEntity
    /// Zeile „Ausrüstung“ (nur im Verlauf). Kommt von außen: eigene Abfragen je Zeile hielten den Verlauf auf (Karte 91BB6798).
    var gearNames: String?
    /// Im Verlauf öffnet die Zeile die Aktivität (Korrektur der Ausrüstung, SPEC 6.3).
    var linked = false

    private var category: SportCategory { SportCatalog.category(for: SportType(rawValue: activity.sportTypeRaw)) }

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
    let activity: ActivityEntity
    let gearNames: String

    private var category: SportCategory { SportCatalog.category(for: SportType(rawValue: activity.sportTypeRaw)) }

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
private struct ActivityGearNames {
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
