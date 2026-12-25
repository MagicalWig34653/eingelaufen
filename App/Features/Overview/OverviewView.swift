import GearCore
import SwiftData
import SwiftUI

/// Overview (SPEC S02) in the track design: headline, the track, open assignments, what to check next.
/// Empty: no statistics, no warnings, only the entry point (SPEC 1.3).
struct OverviewView: View {
    @Binding var showSettings: Bool
    let openGear: (UUID) -> Void
    @Query(sort: \GearEntity.createdAt) private var gear: [GearEntity]
    @Query(filter: #Predicate<ActivityEntity> { $0.deletedAt == nil }, sort: \.startAt, order: .reverse)
    private var activities: [ActivityEntity]
    @Query(sort: \LedgerEntryEntity.occurredAt, order: .reverse) private var ledger: [LedgerEntryEntity]
    @Query private var rules: [MaintenanceRuleEntity]
    @Query private var events: [MaintenanceEventEntity]
    @Query private var installations: [InstallationEntity]
    @Query private var pendings: [PendingEntity]
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showAddGear = false
    @State private var showAddActivity = false

    private var activeGear: [GearEntity] { gear.filter { $0.statusRaw != GearStatus.archived.rawValue } }

    var body: some View {
        Group {
            if activeGear.isEmpty && activities.isEmpty {
                ContentUnavailableView {
                    Label("Noch keine Ausrüstung", systemImage: "figure.outdoor.cycle")
                } description: {
                    Text("Lege dein erstes Ausrüstungsteil an. Mit einer Vorlage genügt ein Name.")
                        .foregroundStyle(Theme.muted)
                } actions: {
                    Button("Erstes Ausrüstungsteil hinzufügen") { showAddGear = true }
                        .buttonStyle(PillButtonStyle())
                        .accessibilityIdentifier("addFirstGear")
                }
            } else {
                content
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .foregroundStyle(Theme.text)
        // The headline is the title; the hidden one still names the back button.
        .navigationTitle("Übersicht")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            ToolbarItem(placement: .topBarLeading) { LogoMark().frame(width: 32, height: 32) }
                .sharedBackgroundVisibility(.hidden)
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

    private var content: some View {
        // Every derivation exactly once per build: it runs on the main thread over the whole stock (card 91BB6798).
        let openAssignments = InboxEntries.count(pendings: pendings, activities: activities)
        let board = board, recentGear = recentGear
        let lanes = Array(board.entries.prefix(4))
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(board.headline)
                    // Capped so that a long gear name does not break inside the word at the largest text sizes.
                    .displayFont(31, relativeTo: .largeTitle, maximum: 34)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("overviewHeadline")
                if lanes.isEmpty {
                    if let focus = board.focus {
                        Card {
                            NavigationLink(value: GearRoute(id: focus)) {
                                disclosure {
                                    Text("Ohne Grenze oder passende Daten lässt sich nichts sagen. Tippe hier. \(LimitTexts.missingLimitQuestion(board.focusCategory))")
                                        .foregroundStyle(Theme.muted)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(.vertical, 7)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("overviewFocus")
                        }
                    }
                } else {
                    TrackOval(lanes: lanes.enumerated().map { index, entry in
                        TrackOval.Lane(id: entry.id, number: index + 1, ratio: entry.standing.ratio, state: entry.standing.state,
                                       accessibilityLabel: String(localized: "Bahn \(index + 1): \(entry.title), \(LimitTexts.status(entry.standing))"))
                    }, count: board.needingCheck, open: openGear)
                    .padding(.vertical, 4)
                }
                if openAssignments > 0 { inboxCard(openAssignments) }
                if !lanes.isEmpty {
                    PageSectionTitle("Als Nächstes prüfen")
                    Card {
                        ForEach(Array(lanes.enumerated()), id: \.element.id) { index, entry in
                            if index > 0 { Divider() }
                            NavigationLink(value: GearRoute(id: entry.id)) { row(entry, number: index + 1) }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("hint.\(entry.name)")
                        }
                    }
                    Text("Eine Runde ist deine eigene Grenze, nicht der echte Verschleiß.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
                if !recentGear.isEmpty {
                    PageSectionTitle("Zuletzt verwendet")
                    Card {
                        ForEach(Array(recentGear.enumerated()), id: \.element.id) { index, g in
                            if index > 0 { Divider() }
                            NavigationLink(value: GearRoute(id: g.id)) { disclosure { GearRow(gear: g) } }
                                .buttonStyle(.plain)
                        }
                    }
                }
                if let last = activities.first {
                    PageSectionTitle("Letzte Aktivität")
                    Card { ActivityRow(activity: last).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading) }
                }
                Card {
                    NavigationLink(value: CostRoute()) {
                        disclosure {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Kosten").font(.body.weight(.semibold))
                                Text("Gesamtkosten und Kosten pro km").font(.footnote).foregroundStyle(Theme.muted)
                            }
                        }
                        .frame(minHeight: 54)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("costsLink")
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    // MARK: Parts

    private func disclosure(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 8) {
            content()
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private func inboxCard(_ count: Int) -> some View {
        let waiting = InboxEntries.rows(pendings: pendings, activities: activities).prefix(2).map { row in
            let sport = DisplayNames.name(for: SportCatalog.category(for: SportType(rawValue: row.activity.sportTypeRaw)))
            guard let meters = row.activity.distanceMeters else { return sport }
            return "\(sport), \(DisplayNames.lengthText(meters))"
        }.joined(separator: ". ")
        return NavigationLink(value: InboxRoute()) {
            HStack(spacing: 14) {
                // At the largest text sizes dot and chevron would squeeze the words into a narrow column.
                if !typeSize.isAccessibilitySize {
                    Circle().fill(Theme.accent).frame(width: 14, height: 14).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(count == 1 ? "1 Aktivität wartet auf Zuordnung" : "\(count) Aktivitäten warten auf Zuordnung")
                        .font(.body.weight(.semibold))
                    if !waiting.isEmpty { Text(waiting).font(.footnote).foregroundStyle(Theme.muted) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize {
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: Theme.cardRadius))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("inboxLink")
    }

    private func row(_ entry: Entry, number: Int) -> some View {
        let urgent = entry.standing.state >= .dueSoon
        let text = VStack(alignment: .leading, spacing: 2) {
            Text(entry.title).font(.body.weight(.semibold))
            TrackLane(ratio: entry.standing.ratio, state: entry.standing.state)
            Text(LimitTexts.status(entry.standing))
                .font(.subheadline.weight(urgent ? .semibold : .regular))
                .foregroundStyle(urgent ? Theme.errorText : Theme.muted)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        let mark = HStack(spacing: 12) {
            Text("\(number)")
                .displayFont(14, relativeTo: .subheadline, maximum: 24)
                .foregroundStyle(Theme.muted)
                .frame(minWidth: 14)
            if let kind = entry.relief {
                ReliefThumbnail(kind: kind, ratio: entry.standing.ratio)
            } else {
                SymbolBadge(systemName: DisplayNames.symbol(forGear: entry.name, category: entry.category)).frame(width: 58)
            }
        }
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 13))
        return layout {
            mark
            text
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bahn \(number): \(entry.title), \(LimitTexts.status(entry.standing))")
    }

    // MARK: Derivations

    private struct Entry: Identifiable {
        var id: UUID
        var name: String
        var title: String
        var category: SportCategory
        var relief: ReliefKind?
        var standing: LimitStanding
    }

    private struct Board {
        var entries: [Entry]
        var needingCheck: Int
        var headline: String
        /// The gear the headline names while nothing can be judged.
        var focus: UUID?
        var focusCategory: SportCategory
    }

    private var board: Board {
        let activeGear = activeGear
        let reports = MaintenanceReports.build(gear: activeGear, rules: rules, events: events, ledger: ledger,
                                               installations: installations, now: Date())
        let byID = Dictionary(activeGear.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let parents = Dictionary(installations.filter { $0.endedAt == nil }.map { ($0.childGearID, $0.parentGearID) },
                                 uniquingKeysWith: { a, _ in a })
        let standings = LimitBoard.ranked(reports)
        let entries = standings.compactMap { standing -> Entry? in
            guard let item = byID[standing.gearID] else { return nil }
            let parent = parents[item.id].flatMap { byID[$0] }
            let category = SportCategory(rawValue: item.categoryRaw) ?? .other
            return Entry(id: item.id, name: item.name,
                         title: parent.map { "\($0.name), \(item.name)" } ?? item.name,
                         category: category,
                         relief: ReliefKind.matching(name: item.name, category: category,
                                                     subtype: item.subtypeRaw.flatMap(SportSubtype.init(rawValue:)),
                                                     isComponent: parent != nil),
                         standing: standing)
        }
        let needingCheck = LimitBoard.needingCheck(entries.map(\.standing))
        let headline: String
        var focus: UUID?
        var focusCategory = SportCategory.other
        if let top = entries.first {
            if needingCheck > 0 {
                headline = LimitTexts.headline(name: top.title, standing: top.standing)
            } else if reports.contains(where: { !$0.intervals.isEmpty && $0.standing == nil }) {
                headline = String(localized: "Kein Hinweis fällig")
            } else {
                headline = String(localized: "Alles läuft rund")
            }
        } else {
            // Name the thing to do next: recently used gear first.
            let candidates = recentGear.map(\.id) + activeGear.map(\.id)
            if let next = LimitBoard.focus(among: candidates, rules: rules.map(\.value)), let item = byID[next.gearID] {
                let title = parents[item.id].flatMap { byID[$0] }.map { "\($0.name), \(item.name)" } ?? item.name
                headline = next.needsLimit ? String(localized: "\(title): Grenze festlegen")
                    : String(localized: "\(title): noch nicht beurteilbar")
                focus = item.id
                focusCategory = SportCategory(rawValue: item.categoryRaw) ?? .other
            } else {
                headline = String(localized: "Ausrüstung hinzufügen")
            }
        }
        return Board(entries: entries, needingCheck: needingCheck, headline: headline, focus: focus, focusCategory: focusCategory)
    }

    /// Up to three recently used items (recorded use only, no estimate).
    private var recentGear: [GearEntity] {
        let byID = Dictionary(activeGear.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var seen = Set<UUID>(), result: [GearEntity] = []
        for entry in ledger {
            let id = entry.gearID
            if seen.insert(id).inserted, let gear = byID[id] { result.append(gear) }
            if result.count == 3 || seen.count == byID.count { break }
        }
        return result
    }
}
