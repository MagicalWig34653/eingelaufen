import Foundation

// M4: Posteingang auf Datensatz-Ebene (SPEC 6.3, 7.1, S05). Rein: lädt den Eintrag aus dem Bestand, reduziert ihn
// (`InboxReducer`) und liefert Eintrag, neue Zuordnungen und – nur auf Wunsch – die gemerkte Regel. Der
// PersistenceActor schreibt alles in einem Commit (A-03) und baut danach das Ledger der Aktivität neu.

public struct InboxResolution: Sendable, Equatable {
    public var pending: PendingAssignment
    public var assignments: [ActivityGearAssignment]
    /// Nur nach erfolgreichem Bestätigen/Wählen mit „merken“, nie bei Dismiss/Später/No-op/Duplikat.
    public var rule: AssignmentRule?
    public var result: InboxResult
}

public struct InboxEntry: Sendable, Equatable, Identifiable {
    public var pending: PendingAssignment
    public var activity: ActivityRecord
    public var id: UUID { pending.id }

    public init(pending: PendingAssignment, activity: ActivityRecord) {
        self.pending = pending
        self.activity = activity
    }
}

/// Was der Posteingang zum Auswählen und Sortieren liest. Auch Datenbankzeilen der App erfüllen das: sie werden erst
/// für die angezeigten Einträge in Werte übersetzt (Karte 91BB6798, Bestand mit hunderten offenen Einträgen).
public protocol InboxPendingRow {
    var id: UUID { get }
    var activityID: UUID { get }
    var inboxState: PendingState { get }
}

public protocol InboxActivityRow {
    var id: UUID { get }
    var startAt: Date { get }
    var deletedAt: Date? { get }
}

extension PendingAssignment: InboxPendingRow {
    public var inboxState: PendingState { state }
}

extension ActivityRecord: InboxActivityRow {}

public enum InboxResolver {

    /// `nil`, wenn es den Eintrag nicht gibt (z. B. veraltete Notification nach Wiederherstellung).
    public static func resolve(_ pendingID: UUID, action: InboxAction, remember: Bool, in dataset: GearDataset, now: Date,
                               makeID: () -> UUID = UUID.init) -> InboxResolution? {
        guard let pending = dataset.pendings.first(where: { $0.id == pendingID }) else { return nil }
        func outcome(_ o: InboxOutcome, rule: AssignmentRule? = nil) -> InboxResolution {
            InboxResolution(pending: o.pending, assignments: o.assignments, rule: rule, result: o.result)
        }

        // Training gelöscht oder unbekannt: nie buchen, der Eintrag wird hinfällig (SPEC 7.1 `obsolete`).
        let activity = dataset.activities.first { $0.id == pending.activityID }
        if activity == nil || activity?.deletedAt != nil {
            return outcome(InboxReducer.reduce(pending, .markObsolete, now: now, makeID: makeID))
        }

        // Auswahl nur aus vorhandenen Gegenständen (Schutz vor veralteten Dialogen).
        if case let .choose(gear) = action {
            let known = Set(dataset.gear.map(\.id))
            if gear.contains(where: { !known.contains($0) }) {
                return InboxResolution(pending: pending, assignments: [], rule: nil, result: .noOp(.unknownGear))
            }
        }

        let reduced = InboxReducer.reduce(pending, action, now: now, makeID: makeID)
        guard remember, reduced.result == .applied, !reduced.assignments.isEmpty, let activity else {
            return outcome(reduced)
        }
        let rule = RuleLearning.rememberRule(for: activity, gear: reduced.assignments.map(\.gearID),
                                             existing: dataset.assignmentRules, now: now, id: makeID())
        return outcome(reduced, rule: rule)
    }

    /// Schreibt das Ergebnis in den Bestand. Bei `noOp` ändert sich nur, was der Reducer ausdrücklich zurückgibt (nichts).
    public static func apply(_ resolution: InboxResolution, to dataset: GearDataset) -> GearDataset {
        guard resolution.result == .applied else { return dataset }
        var next = dataset
        if let i = next.pendings.firstIndex(where: { $0.id == resolution.pending.id }) { next.pendings[i] = resolution.pending }
        next.assignments += resolution.assignments
        if let rule = resolution.rule { next.assignmentRules.append(rule) }
        return next
    }
}

public enum InboxQuery {
    /// Offene Einträge (unresolved, suggested, ignored) mit lebender Aktivität, neueste Aktivität zuerst (S05).
    public static func open(in dataset: GearDataset) -> [InboxEntry] {
        openRows(dataset.pendings, activities: dataset.activities).map { InboxEntry(pending: $0.pending, activity: $0.activity) }
    }

    /// Wie `open(in:)`, liefert aber die Zeilen selbst. `startAt` wird je offener Aktivität genau einmal gelesen.
    public static func openRows<P: InboxPendingRow, A: InboxActivityRow>(_ pendings: [P], activities: [A])
        -> [(pending: P, activity: A)] {
        matches(pendings, activities: activities).map { (row: $0, startAt: $0.activity.startAt) }.sorted {
            $0.startAt != $1.startAt ? $0.startAt > $1.startAt : $0.row.pending.id.uuidString < $1.row.pending.id.uuidString
        }.map(\.row)
    }

    /// Anzahl für die Übersicht: ohne zu sortieren.
    public static func openCount<P: InboxPendingRow, A: InboxActivityRow>(_ pendings: [P], activities: [A]) -> Int {
        matches(pendings, activities: activities).count
    }

    public static func openCount(in dataset: GearDataset) -> Int { openCount(dataset.pendings, activities: dataset.activities) }

    /// Je ein Knopf auf der Zuordnungskarte (Karte 6B8506DE): was zum Zeitpunkt der Aktivität nutzbar war und zur
    /// Sportart passt oder als Kandidat im Eintrag steht, nach Namen. Verbaute Komponenten zählen über ihr Elternteil.
    public static func choices(for entry: InboxEntry, in context: AssignmentContext) -> [GearItem] {
        let time = entry.activity.startAt
        let category = SportCatalog.category(for: entry.activity.sportType)
        let candidates = Set(entry.pending.candidateGearIDs)
        return context.gear.filter { item in
            AssignmentEngine.isAvailable(item, at: time, in: context)
                && (candidates.contains(item.id)
                    || item.category == category && !AssignmentEngine.isMounted(item.id, at: time, in: context))
        }.sorted {
            switch $0.name.localizedStandardCompare($1.name) {
            case .orderedAscending: true
            case .orderedDescending: false
            case .orderedSame: $0.id.uuidString < $1.id.uuidString
            }
        }
    }

    private static func matches<P: InboxPendingRow, A: InboxActivityRow>(_ pendings: [P], activities: [A])
        -> [(pending: P, activity: A)] {
        let open = pendings.compactMap { p in p.inboxState.isFinal ? nil : (row: p, activityID: p.activityID) }
        guard !open.isEmpty else { return [] }
        let wanted = Set(open.map(\.activityID))
        var live: [UUID: A] = [:]
        for activity in activities {
            let id = activity.id
            if wanted.contains(id), live[id] == nil, activity.deletedAt == nil { live[id] = activity }
        }
        return open.compactMap { entry in live[entry.activityID].map { (entry.row, $0) } }
    }
}
