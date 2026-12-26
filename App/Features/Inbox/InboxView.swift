import GearCore
import SwiftData
import SwiftUI

/// Zuordnungs-Posteingang (SPEC S05): offene Aktivitäten, je passendem Teil ein Knopf (der Vorschlag hervorgehoben),
/// „Ändern“/„Mehrere wählen“ (mehrere Teile in einem Dialog), „Nicht zuordnen“ als gültige Entscheidung.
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
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \GearEntity.name) private var gear: [GearEntity]
    @Query private var statusChanges: [GearStatusChangeEntity]
    @Query private var installations: [InstallationEntity]
    @Environment(AppModel.self) private var model
    @State private var editing: InboxEntry?
    /// So viele Karten stehen in der Liste; beim Scrollen ans Ende kommen weitere dazu. Hunderte auf einmal hielten
    /// den Bildschirm beim Öffnen und nach jedem Tipp auf (Karte 91BB6798).
    @State private var limit = Self.page
    private static let page = 20

    private func activityRow(_ id: UUID) -> ActivityEntity? {
        try? modelContext.fetch(FetchDescriptor<ActivityEntity>(predicate: #Predicate { $0.id == id })).first
    }

    private func name(_ id: UUID) -> String? { gear.first { $0.id == id }?.name }

    private func loadMore() {
        #if DEBUG
        if InboxPagingHold.postpone({ limit += Self.page }) { return }
        #endif
        limit += Self.page
    }

    var body: some View {
        let shown = entries.prefix(limit)
        // Einmal je Aufbau, nicht je Karte.
        let context = AssignmentContext(gear: gear.map(\.value), statusChanges: statusChanges.map(\.value),
                                        installations: installations.map(\.value))
        Group {
            if entries.isEmpty {
                ContentUnavailableView {
                    Label("Alles zugeordnet", systemImage: "checkmark.circle")
                } description: {
                    Text("Neue Aktivitäten, bei denen die Ausrüstung nicht eindeutig ist, erscheinen hier.")
                }
                .accessibilityIdentifier("inboxEmpty")
            } else {
                List {
                    ForEach(shown) { entry in
                        InboxCard(entry: entry, choices: InboxQuery.choices(for: entry, in: context), gearName: name,
                                  onChange: { editing = entry })
                    }
                    if entries.count > shown.count {
                        HStack(spacing: 8) {
                            ProgressView().accessibilityHidden(true)
                            Text(entries.count - shown.count == 1 ? "Noch 1 ältere Aktivität" : "Noch \(entries.count - shown.count) ältere Aktivitäten")
                        }
                            .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 44)
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("inboxMore")
                            .onAppear { loadMore() }
                            // Neu je Stufe: bleibt die Zeile sichtbar, lädt sie die nächste.
                            .id(limit)
                    }
                }
                .accessibilityIdentifier("inboxList")
            }
        }
        .sheet(item: $editing) { entry in
            if let activity = activityRow(entry.activity.id) {
                AssignSheet(activity: activity, initial: Set(entry.pending.proposedGearIDs), showsRemember: true,
                            allowsEmpty: false) { gear, remember in
                    await model.run(.resolvePending(id: entry.pending.id, action: .choose(gear: gear), remember: remember)) != nil
                }
            }
        }
    }
}

private struct InboxCard: View {
    let entry: InboxEntry
    let choices: [GearItem]
    let gearName: (UUID) -> String?
    let onChange: () -> Void
    @Environment(AppModel.self) private var model
    @State private var remember = false

    private var pending: PendingAssignment { entry.pending }
    private var activity: ActivityRecord { entry.activity }
    private var category: SportCategory { SportCatalog.category(for: activity.sportType) }
    private var hasProposal: Bool { !pending.proposedGearIDs.isEmpty && (pending.state == .suggested || pending.state == .ignored) }
    private var proposal: String { pending.proposedGearIDs.compactMap(gearName).joined(separator: ", ") }
    /// Ein Vorschlag aus genau einem Teil steht nur einmal da, nämlich hervorgehoben.
    private var others: [GearItem] {
        guard hasProposal, pending.proposedGearIDs.count == 1 else { return choices }
        return choices.filter { $0.id != pending.proposedGearIDs[0] }
    }

    var body: some View {
        Section {
            HStack(spacing: 12) {
                SymbolBadge(systemName: DisplayNames.symbol(for: category))
                VStack(alignment: .leading, spacing: 2) {
                    Text(DisplayNames.name(for: category)).font(.body.weight(.semibold))
                    Text(activity.startAt.formatted(date: .abbreviated, time: .shortened)).font(.footnote).foregroundStyle(.secondary)
                    Text("\(DisplayNames.durationText(activity.durationSeconds)) · \(DisplayNames.distance(activity.distanceMeters.map { .measured($0, isComplete: true) } ?? .noData))")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(minHeight: 48)
            .accessibilityElement(children: .combine)

            if hasProposal {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Vorschlag", systemImage: "lightbulb").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    Text(InboxTexts.reason(pending.reason)).font(.footnote).foregroundStyle(.secondary)
                }
            } else {
                Text(InboxTexts.reason(pending.reason)).font(.footnote).foregroundStyle(.secondary)
            }

            // Ein Tipp ordnet zu (Karte 6B8506DE).
            if hasProposal || !others.isEmpty {
                VStack(spacing: 8) {
                    if hasProposal {
                        Button { confirm() } label: {
                            // Kein `Label`: in der Liste rückt es das Symbol in die Randspalte und färbt es wie den Grund.
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark")
                                Text(proposal).fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity, minHeight: 36)
                        }
                        .prominentAction()
                        .accessibilityLabel("Vorschlag bestätigen: \(proposal)")
                        .accessibilityIdentifier("inboxConfirm")
                    }
                    ForEach(others) { item in
                        Button { choose(item.id) } label: {
                            Text(item.name).frame(maxWidth: .infinity, minHeight: 36)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel("Zuordnen: \(item.name)")
                        .accessibilityIdentifier("inboxGear.\(item.name)")
                    }
                }
                Toggle("Für ähnliche Aktivitäten merken", isOn: $remember).accessibilityIdentifier("inboxRemember")
                HStack(spacing: 12) { changeButton.buttonStyle(.bordered); dismissButton }
            } else {
                // Ohne Knöpfe steht die Hauptaktion untereinander: der längere Text bricht sonst in der Zeile um.
                VStack(spacing: 12) { changeButton.prominentAction(); dismissButton }
            }
        }
    }

    private var dismissButton: some View {
        Button { dismissEntry() } label: {
            Text("Nicht zuordnen").frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("inboxDismiss")
    }

    private var changeButton: some View {
        Button(action: onChange) {
            Text(changeTitle).frame(maxWidth: .infinity, minHeight: 36)
        }
        .accessibilityIdentifier("inboxChange")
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
