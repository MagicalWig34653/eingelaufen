import Foundation
import GearCore
import SwiftData

/// Navigationsziele (wertbasiert, wie `GearRoute`: Ziele am Stack-Wurzel, nie Closure-Ziele).
struct InboxRoute: Hashable {}
struct ActivityRoute: Hashable { let id: UUID }

/// Brücke zwischen `@Query`-Zeilen und den Kernfunktionen: die Regeln für „offen“ und die Reihenfolge stehen nur im Kern.
enum InboxEntries {
    /// Offene Zeilen in der Reihenfolge des Posteingangs; Werte bildet erst, wer eine Zeile anzeigt (`entry`).
    static func rows(pendings: [PendingEntity], activities: [ActivityEntity]) -> [(pending: PendingEntity, activity: ActivityEntity)] {
        InboxQuery.openRows(pendings, activities: activities)
    }

    static func entry(_ row: (pending: PendingEntity, activity: ActivityEntity)) -> InboxEntry {
        InboxEntry(pending: row.pending.value, activity: row.activity.value)
    }

    /// All open entries as values, newest first. Reads off the main thread (`stockValue`).
    static func load(_ context: ModelContext) throws -> [InboxEntry] {
        let pendings = try context.fetch(FetchDescriptor<PendingEntity>(predicate: PendingEntity.open))
        let ids = pendings.map(\.activityID)
        let activities = try context.fetch(FetchDescriptor<ActivityEntity>(predicate: #Predicate { ids.contains($0.id) }))
        return rows(pendings: pendings, activities: activities).map(entry)
    }

    static func count(pendings: [PendingEntity], activities: [ActivityEntity]) -> Int {
        InboxQuery.openCount(pendings, activities: activities)
    }
}

extension PendingEntity {
    /// Entries that are not final, so screens load only these (and their activities), not the whole history.
    static var open: Predicate<PendingEntity> {
        #Predicate { $0.stateRaw != "resolved" && $0.stateRaw != "dismissed" && $0.stateRaw != "obsolete" }
    }
}

extension PendingEntity: InboxPendingRow {
    var inboxState: PendingState { PendingState(rawValue: stateRaw) ?? .unresolved }
}

extension ActivityEntity: InboxActivityRow {}

/// Texte zur Begründung eines Vorschlags (SPEC 6.2 Schritt 5): sagt, woher er kommt, und nie „sicher“ bei bloßer Heuristik.
enum InboxTexts {
    static func reason(_ reason: AssignmentReason?) -> String {
        switch reason {
        case .history: "Du hast ähnliche Aktivitäten zuletzt so zugeordnet."
        case .rule: "Nach einer deiner Regeln."
        case .defaultPreset, .preset: "Nach deinem Set."
        case .soleCandidate: "Das einzige passende Teil."
        case .unavailableMembersDropped: "Einige Teile des Sets waren damals nicht verfügbar."
        case .replacementAmbiguous: "Die Aktivität wurde ersetzt, die Zuordnung ist nicht eindeutig."
        case .conflictingRules: "Mehrere Regeln passen gleich gut."
        case .multipleCandidates, .noCandidates, nil: "Mehrere Teile passen gleich gut."
        }
    }
}
