import GearCore
import SwiftData
import SwiftUI

/// Assignment inbox (SPEC S05): per open activity one choice card for each fitting gear (the proposal outlined),
/// "Ändern"/"Mehrere wählen" (several items in one dialog) and "Nicht zuordnen" as a valid decision.
struct InboxView: View {
    @State private var entries: [InboxEntry]?

    var body: some View {
        Group {
            if let entries { InboxList(entries: entries) } else { StockPlaceholder() }
        }
        .stockValue($entries, key: 0) { try InboxEntries.load($0) }
        .navigationTitle("Zuordnung")
    }
}

/// Gets finished values: a `@Query` over hundreds of open entries reloads them on the main thread after every tap (M9.3).
private struct InboxList: View {
    let entries: [InboxEntry]
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    @Query private var statusChanges: [GearStatusChangeEntity]
    @Query private var installations: [InstallationEntity]
    @Environment(\.modelContext) private var store
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var editing: InboxEntry?
    /// So many entries are in the list; scrolling to the end adds more. Hundreds at once stalled the screen on
    /// opening and after every tap (card 91BB6798).
    @State private var limit = Self.page
    private static let page = 20
    /// Lanes follow after the first frame and are read off the main thread: opening the inbox must not wait for the ledger.
    @State private var standings: [UUID: LimitStanding]?

    private func loadMore() {
        #if DEBUG
        if InboxPagingHold.postpone({ limit += Self.page }) { return }
        #endif
        limit += Self.page
    }

    private func activityRow(_ id: UUID) -> ActivityEntity? {
        try? store.fetch(FetchDescriptor<ActivityEntity>(predicate: #Predicate { $0.id == id })).first
    }

    var body: some View {
        let shown = entries.prefix(limit)
        // Once per build, not per entry.
        let context = AssignmentContext(gear: gear.map(\.value), statusChanges: statusChanges.map(\.value),
                                        installations: installations.map(\.value))
        let offers = shown.map { ($0, InboxQuery.choices(for: $0, in: context)) }
        let pictures = pictures(for: offers)
        let offered = Set(pictures.keys)
        // A List, not a scroll view: rows are recycled and only the visible ones are built.
        List {
            if entries.isEmpty {
                empty.inboxRow()
            } else {
                ScreenHeadline(text: "Womit warst du unterwegs?").inboxRow(top: 0, bottom: 0)
                ForEach(offers, id: \.0.id) { entry, choices in
                    InboxEntryView(entry: entry, choices: choices, pictures: pictures, standings: standings ?? [:], onChange: { editing = entry })
                        // In a list row long lines were cut off at the largest text sizes; ask for the full height.
                        .fixedSize(horizontal: false, vertical: true)
                        .inboxRow()
                }
                if entries.count > shown.count {
                    HStack(spacing: 8) {
                        ProgressView().accessibilityHidden(true)
                        Text(entries.count - shown.count == 1 ? "Noch 1 ältere Aktivität" : "Noch \(entries.count - shown.count) ältere Aktivitäten")
                    }
                    .font(.footnote).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("inboxMore")
                    .onAppear { loadMore() }
                    // New per step: while the row stays visible it loads the next one.
                    .id(limit)
                    .inboxRow()
                }
            }
        }
        .listStyle(.plain)
        .paperList()
        .accessibilityIdentifier("inboxList")
        .foregroundStyle(Theme.text)
        .headlineInContent()
        .stockValue($standings, key: offered) { [offered] context in try InboxLanes.load(context, of: offered) }
        .headlineInContent()
        .sheet(item: $editing) { entry in
            if let activity = activityRow(entry.activity.id) {
                AssignSheet(activity: activity, initial: Set(entry.pending.proposedGearIDs), showsRemember: true,
                            allowsEmpty: false) { gear, remember in
                    await model.run(.resolvePending(id: entry.pending.id, action: .choose(gear: gear), remember: remember)) != nil
                }
            }
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ScreenHeadline(text: "Alles zugeordnet")
                Text("Neue Aktivitäten, bei denen die Ausrüstung nicht eindeutig ist, erscheinen hier.")
                    .foregroundStyle(Theme.muted)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("inboxEmpty")
            Button("Zur Übersicht") { dismiss() }.buttonStyle(PillButtonStyle())
        }
    }

    /// Name and picture of every gear offered on the shown entries, derived once.
    private func pictures(for offers: [(InboxEntry, [GearItem])]) -> [UUID: ChoicePicture] {
        var ids = Set<UUID>()
        for (entry, choices) in offers {
            ids.formUnion(choices.map(\.id))
            ids.formUnion(entry.pending.proposedGearIDs)
        }
        let found = gear.filter { ids.contains($0.id) }.map { item in
            let category = SportCategory(rawValue: item.categoryRaw) ?? .other
            return (item.id, ChoicePicture(
                name: item.name, category: category,
                relief: ReliefKind.matching(name: item.name, category: category,
                                            subtype: item.subtypeRaw.flatMap(SportSubtype.init(rawValue:)),
                                            isComponent: false)))
        }
        return Dictionary(found, uniquingKeysWith: { a, _ in a })
    }
}

/// The lane of each offered gear: its own limit or the most urgent one of a mounted part.
private enum InboxLanes {
    static func load(_ context: ModelContext, of ids: Set<UUID>) throws -> [UUID: LimitStanding] {
        let rules = try context.fetch(FetchDescriptor<MaintenanceRuleEntity>())
        let events = try context.fetch(FetchDescriptor<MaintenanceEventEntity>())
        let installations = try context.fetch(FetchDescriptor<InstallationEntity>())
        let mounted = installations.filter { $0.endedAt == nil && ids.contains($0.parentGearID) }
        let parts = Dictionary(grouping: mounted, by: \.parentGearID).mapValues { $0.map(\.childGearID) }
        let involved = ids.union(mounted.map(\.childGearID))
        let limited = Array(involved.intersection(rules.map(\.gearID) + events.map(\.gearID)))
        guard !limited.isEmpty else { return [:] }
        let ledger = try context.fetch(FetchDescriptor<LedgerEntryEntity>(predicate: #Predicate { limited.contains($0.gearID) }))
        let gear = try context.fetch(FetchDescriptor<GearEntity>())
        let reports = MaintenanceReports.build(gear: gear.filter { involved.contains($0.id) }, rules: rules, events: events,
                                               ledger: ledger, installations: installations, now: Date())
        let found = ids.compactMap { id in
            LimitBoard.standing(of: id, parts: parts[id] ?? [], in: reports).map { (id, $0) }
        }
        return Dictionary(found, uniquingKeysWith: { a, _ in a })
    }
}

private struct ChoicePicture {
    var name: String
    var category: SportCategory
    var relief: ReliefKind?
}

private extension View {
    /// Entries sit directly on the paper, 30 points apart.
    func inboxRow(top: CGFloat = 15, bottom: CGFloat = 15) -> some View {
        timelineRows().listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
    }
}

private struct InboxEntryView: View {
    let entry: InboxEntry
    let choices: [GearItem]
    let pictures: [UUID: ChoicePicture]
    let standings: [UUID: LimitStanding]
    let onChange: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var remember = false

    private var pending: PendingAssignment { entry.pending }
    private var activity: ActivityRecord { entry.activity }
    private var category: SportCategory { SportCatalog.category(for: activity.sportType) }
    private var hasProposal: Bool { !pending.proposedGearIDs.isEmpty && (pending.state == .suggested || pending.state == .ignored) }
    private var proposal: String { pending.proposedGearIDs.compactMap { pictures[$0]?.name }.joined(separator: ", ") }
    /// A proposal of exactly one item is listed only once, as the outlined card.
    private var others: [GearItem] {
        guard hasProposal, pending.proposedGearIDs.count == 1 else { return choices }
        return choices.filter { $0.id != pending.proposedGearIDs[0] }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            summary.padding(.bottom, 5)

            if hasProposal {
                Button { confirm() } label: {
                    card(pending.proposedGearIDs.first, name: proposal,
                         badge: pending.reason == .history ? "Wie zuletzt" : "Vorschlag", outlined: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(spoken("Vorschlag bestätigen: \(proposal)", pending.proposedGearIDs.first))
                .accessibilityIdentifier("inboxConfirm")
            }
            ForEach(others) { item in
                Button { choose(item.id) } label: { card(item.id, name: item.name, badge: nil, outlined: false) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(spoken("Zuordnen: \(item.name)", item.id))
                    .accessibilityIdentifier("inboxGear.\(item.name)")
            }

            if hasProposal || !others.isEmpty {
                Toggle(isOn: $remember) { Text("Für ähnliche Aktivitäten merken").font(.body.weight(.semibold)) }
                    .tint(Theme.accent)
                    .accessibilityIdentifier("inboxRemember")
                    .padding(.horizontal, 15)
                    .padding(.vertical, 11)
                    .panelCard()
                    .padding(.top, 5)
            }
            buttons.padding(.top, 5)
        }
    }

    private var summary: some View {
        let distance = activity.distanceMeters.map { DisplayNames.lengthText($0) }
        let duration = DisplayNames.durationText(activity.durationSeconds)
        return VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    BigValue(text: distance ?? duration).fixedSize()
                    Spacer(minLength: 14)
                    if distance != nil { Text(duration).foregroundStyle(Theme.muted).fixedSize() }
                }
                VStack(alignment: .leading, spacing: 2) {
                    BigValue(text: distance ?? duration)
                    if distance != nil { Text(duration).foregroundStyle(Theme.muted) }
                }
            }
            Text("\(DisplayNames.name(for: category)), \(activity.startAt.formatted(date: .abbreviated, time: .shortened))")
                .foregroundStyle(Theme.muted)
            if distance == nil {
                Text("Ohne gemessene Distanz").font(.footnote).foregroundStyle(Theme.muted)
            }
            Text(InboxTexts.reason(pending.reason)).font(.footnote).foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
    }

    private func card(_ id: UUID?, name: String, badge: LocalizedStringKey?, outlined: Bool) -> some View {
        let picture = id.flatMap { pictures[$0] }
        let standing = id.flatMap { standings[$0] }
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Group {
                // Without a limit the relief has no tread (a dark square for a tyre): the sport symbol reads better.
                if let kind = picture?.relief, let standing {
                    ReliefThumbnail(kind: kind, ratio: standing.ratio)
                } else {
                    SymbolBadge(systemName: DisplayNames.symbol(forGear: name, category: picture?.category ?? category))
                }
            }
            .frame(width: 66, height: 62)
            VStack(alignment: .leading, spacing: 2) {
                if let badge { Text(badge).font(.footnote).foregroundStyle(Theme.muted) }
                Text(name).font(.body.weight(.semibold))
                if let standing {
                    TrackLane(ratio: standing.ratio, state: standing.state)
                    if standing.state >= .dueSoon {
                        Text(LimitTexts.status(standing)).font(.footnote.weight(.semibold)).foregroundStyle(Theme.errorText)
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .panelCard(radius: 26)
        .overlay {
            if outlined { RoundedRectangle(cornerRadius: 26).strokeBorder(Theme.accent, lineWidth: 2.5) }
        }
        .contentShape(RoundedRectangle(cornerRadius: 26))
    }

    /// The lane is decoration for VoiceOver, so the card label says the status too.
    private func spoken(_ action: String.LocalizationValue, _ id: UUID?) -> String {
        let text = String(localized: action)
        guard let standing = id.flatMap({ standings[$0] }) else { return text }
        return "\(text), \(LimitTexts.status(standing))"
    }

    private var buttons: some View {
        VStack(spacing: 9) {
            Button(changeTitle, action: onChange)
                .buttonStyle(PillButtonStyle(filled: !hasProposal && others.isEmpty))
                .accessibilityIdentifier("inboxChange")
            Button("Nicht zuordnen") { dismissEntry() }
                .buttonStyle(PillButtonStyle(filled: false))
                .accessibilityIdentifier("inboxDismiss")
        }
    }

    private var changeTitle: LocalizedStringKey {
        if hasProposal { return "Ändern" }
        return others.isEmpty ? "Ausrüstung wählen" : "Mehrere wählen"
    }

    private func choose(_ gear: UUID) {
        let id = pending.id, remember = remember
        Task { await model.run(.resolvePending(id: id, action: .choose(gear: [gear]), remember: remember)) }
    }

    private func confirm() {
        let revision = pending.proposalRevision, id = pending.id, remember = remember
        Task { await model.run(.resolvePending(id: id, action: .confirm(proposalRevision: revision), remember: remember)) }
    }

    private func dismissEntry() {
        let id = pending.id
        Task { await model.run(.resolvePending(id: id, action: .dismiss, remember: false)) }
    }
}
