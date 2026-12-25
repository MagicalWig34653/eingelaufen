import GearCore
import SwiftData
import SwiftUI

/// Übersicht (SPEC S02). Leer: keine Statistiken, keine Warnungen, nur der Einstieg (SPEC 1.3).
struct OverviewView: View {
    @Binding var showSettings: Bool
    @Query(sort: \GearEntity.createdAt) private var gear: [GearEntity]
    @State private var data: OverviewData?
    @State private var showAddGear = false
    @State private var showAddActivity = false

    private var activeGear: [GearEntity] { gear.filter { $0.statusRaw != GearStatus.archived.rawValue } }

    var body: some View {
        Group {
            if data == nil {
                StockPlaceholder()
            } else if activeGear.isEmpty && data?.activityCount == 0 {
                ContentUnavailableView {
                    Label("Noch keine Ausrüstung", systemImage: "figure.outdoor.cycle")
                } description: {
                    Text("Lege dein erstes Ausrüstungsteil an. Mit einer Vorlage genügt ein Name.")
                } actions: {
                    Button("Erstes Ausrüstungsteil hinzufügen") { showAddGear = true }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .accessibilityIdentifier("addFirstGear")
                }
            } else if let data {
                let openAssignments = data.openCount, hints = data.hints
                let recentGear = data.recentGearIDs.compactMap { id in activeGear.first { $0.id == id } }
                List {
                    if openAssignments > 0 {
                        Section("Zuordnung offen") {
                            NavigationLink(value: InboxRoute()) {
                                Label(openAssignments == 1 ? "1 Aktivität wartet auf Zuordnung" : "\(openAssignments) Aktivitäten warten auf Zuordnung",
                                      systemImage: "tray")
                                    .font(.body.weight(.semibold))
                                    .frame(minHeight: 44, alignment: .leading)
                            }
                            .accessibilityIdentifier("inboxLink")
                        }
                    }
                    Section("Status") {
                        LabeledContent("Ausrüstung", value: "\(activeGear.count)")
                        LabeledContent("Aktivitäten", value: data.activityCount.formatted())
                    }
                    Section {
                        NavigationLink(value: CostRoute()) {
                            VStack(alignment: .leading, spacing: 2) {
                                Label("Kosten", systemImage: "eurosign.circle").font(.body.weight(.semibold))
                                Text("Gesamtkosten und Kosten pro km").font(.footnote).foregroundStyle(.secondary)
                            }
                            .frame(minHeight: 44, alignment: .leading)
                        }
                        .accessibilityIdentifier("costsLink")
                    }
                    if !hints.isEmpty {
                        Section {
                            ForEach(hints, id: \.id) { hint in
                                NavigationLink(value: GearRoute(id: hint.gearID)) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(hint.gearName).font(.body.weight(.semibold))
                                        let style = DisplayNames.statusStyle(for: hint.state)
                                        Label {
                                            Text(hint.text).foregroundStyle(.secondary)
                                        } icon: {
                                            Image(systemName: style.symbol).foregroundStyle(style.color)
                                        }
                                        .font(.footnote)
                                    }
                                    .frame(minHeight: 44, alignment: .leading)
                                }
                                .accessibilityIdentifier("hint.\(hint.gearName)")
                            }
                        } header: {
                            Text("Wartung prüfen")
                        } footer: {
                            Text("Hinweise beruhen auf deinen eigenen Intervallen, nicht auf dem tatsächlichen Verschleiß.")
                        }
                    }
                    if !recentGear.isEmpty {
                        Section("Zuletzt verwendet") {
                            ForEach(recentGear, id: \.id) { g in
                                NavigationLink(value: GearRoute(id: g.id)) { GearRow(gear: g) }
                            }
                        }
                    }
                    if let last = data.last {
                        Section("Letzte Aktivität") { ActivityRow(activity: last) }
                    }
                }
            }
        }
        .stockValue($data, key: 0) { try OverviewData.load($0) }
        .navigationTitle("Übersicht")
        .toolbar {
            SettingsToolbarButton(showSettings: $showSettings)
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Ausrüstung hinzufügen", systemImage: "plus.circle") { showAddGear = true }
                        .accessibilityIdentifier("menuAddGear")
                    Button("Aktivität eintragen", systemImage: "figure.run") { showAddActivity = true }
                        .accessibilityIdentifier("menuAddActivity")
                } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Hinzufügen")
                    .accessibilityIdentifier("addMenu")
            }
        }
        .sheet(isPresented: $showAddGear) { AddGearView() }
        .sheet(isPresented: $showAddActivity) { ManualActivityView(preselectedGearID: nil) }
    }
}

/// What the overview shows beside the gear itself, read off the main thread.
struct OverviewData: Sendable {
    struct Hint: Sendable { var gearID: UUID; var gearName: String; var text: String; var state: RuleState; var id: String { "\(gearID)" } }

    var activityCount: Int
    var openCount: Int
    var last: ActivityRecord?
    var hints: [Hint]
    var recentGearIDs: [UUID]

    static func load(_ context: ModelContext) throws -> OverviewData {
        let alive = #Predicate<ActivityEntity> { $0.deletedAt == nil }
        var newest = FetchDescriptor<ActivityEntity>(predicate: alive, sortBy: [SortDescriptor(\.startAt, order: .reverse)])
        newest.fetchLimit = 1
        let pendings = try context.fetch(FetchDescriptor<PendingEntity>(predicate: PendingEntity.open))
        let ids = pendings.map(\.activityID)
        let waiting = try context.fetch(FetchDescriptor<ActivityEntity>(predicate: #Predicate { ids.contains($0.id) }))
        let active = try context.fetch(FetchDescriptor<GearEntity>(sortBy: [SortDescriptor(\.createdAt)]))
            .filter { $0.statusRaw != GearStatus.archived.rawValue }
        return OverviewData(activityCount: try context.fetchCount(FetchDescriptor<ActivityEntity>(predicate: alive)),
                            openCount: InboxEntries.count(pendings: pendings, activities: waiting),
                            last: try context.fetch(newest).first?.value,
                            hints: try hints(context, activeGear: active),
                            recentGearIDs: try recent(context, activeGear: Set(active.map(\.id))))
    }

    /// Höchstens drei Hinweise (SPEC S02), nur für aktive Ausrüstung; Text sagt „Prüfen“, nicht „Ersetzen“.
    private static func hints(_ context: ModelContext, activeGear: [GearEntity]) throws -> [Hint] {
        let rules = try context.fetch(FetchDescriptor<MaintenanceRuleEntity>())
        let events = try context.fetch(FetchDescriptor<MaintenanceEventEntity>())
        // Only the ledger a report can read.
        let ids = Array(Set(rules.map(\.gearID)).union(events.map(\.gearID)))
        let ledger = try context.fetch(FetchDescriptor<LedgerEntryEntity>(predicate: #Predicate { ids.contains($0.gearID) }))
        let reports = MaintenanceReports.build(gear: activeGear, rules: rules, events: events, ledger: ledger,
                                               installations: try context.fetch(FetchDescriptor<InstallationEntity>()), now: Date())
        let byGear = Dictionary(reports.map { ($0.gearID, $0) }, uniquingKeysWith: { a, _ in a })
        return MaintenanceEvaluator.topHints(reports, limit: 3).compactMap { h in
            guard let name = activeGear.first(where: { $0.id == h.gearID })?.name, let report = byGear[h.gearID] else { return nil }
            let text: String
            switch h.source {
            case .interval:
                text = report.intervals.first { $0.rule.id == h.ruleID }.map(DisplayNames.summary) ?? DisplayNames.name(for: h.state)
            case .measurement:
                text = String(localized: "Messgrenze erreicht: Prüfen")
            }
            return Hint(gearID: h.gearID, gearName: name, text: text, state: h.state)
        }
    }

    /// Bis zu drei zuletzt genutzte Gegenstände (nur belegte Nutzung, keine Schätzung). Read page by page, newest first.
    private static func recent(_ context: ModelContext, activeGear: Set<UUID>) throws -> [UUID] {
        var page = FetchDescriptor<LedgerEntryEntity>(sortBy: [SortDescriptor(\.occurredAt, order: .reverse)])
        page.fetchLimit = 500
        var seen = Set<UUID>(), result: [UUID] = []
        while true {
            let entries = try context.fetch(page)
            for entry in entries {
                let id = entry.gearID
                if seen.insert(id).inserted, activeGear.contains(id) { result.append(id) }
                if result.count == 3 || result.count == activeGear.count { return result }
            }
            if entries.count < 500 { return result }
            page.fetchOffset = (page.fetchOffset ?? 0) + 500
        }
    }
}
