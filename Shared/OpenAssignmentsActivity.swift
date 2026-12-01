import ActivityKit
import AppIntents
import Foundation
import GearCore

// M7: gemeinsam für App und Widget-Extension (PLATTFORM F-08: Intent-Typen gehören in beide Targets). Die Extension
// rendert nur den `ContentState`; `perform()` läuft im App-Prozess und schreibt über den `PersistenceActor` (A-05).

/// Höchstens eine Aktivität „Offene Zuordnungen“ (ARCHITEKTUR 6.2). Keine statischen Daten: alles steht im Zustand.
struct OpenAssignmentsAttributes: ActivityAttributes {
    typealias ContentState = LiveActivityContent
}

/// Deep Link „Weitere“ und Tippen auf die Aktivität: Posteingang.
enum EingelaufenLinks {
    static let inbox = URL(string: "eingelaufen://inbox")!
}

/// Ein Tap auf eine Taste der Live Activity, als einfache Werte.
struct LiveActivityTap: Hashable, Sendable {
    var pendingID: UUID
    var proposalRevision: Int
    var kind: LiveActivityButton.Kind
    var gearIDs: [UUID]

    var action: InboxAction {
        LiveActivityButton(kind: kind, gearIDs: gearIDs, title: "").action(proposalRevision: proposalRevision)
    }
}

/// Taste „Vorschlag übernehmen“ bzw. „Wählen“. Läuft ohne die App zu öffnen (F-08); bei gesperrtem Gerät führt das
/// System sie erst nach dem Entsperren aus.
struct ResolveAssignmentIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Zuordnung bestätigen"
    static let isDiscoverable = false

    @Parameter(title: "Eintrag") var pendingID: String
    @Parameter(title: "Vorschlagsstand") var proposalRevision: Int
    @Parameter(title: "Art") var kind: String
    @Parameter(title: "Ausrüstung") var gearIDs: String

    init() {}

    init(_ tap: LiveActivityTap) {
        pendingID = tap.pendingID.uuidString
        proposalRevision = tap.proposalRevision
        kind = tap.kind.rawValue
        gearIDs = LiveActivityButton.parameter(for: tap.gearIDs)
    }

    /// `nil`, wenn ein Parameter unlesbar ist (nie raten).
    var tap: LiveActivityTap? {
        guard let id = UUID(uuidString: pendingID), let kind = LiveActivityButton.Kind(rawValue: kind),
              let gear = LiveActivityButton.gearIDs(from: gearIDs) else { return nil }
        return LiveActivityTap(pendingID: id, proposalRevision: proposalRevision, kind: kind, gearIDs: gear)
    }

    func perform() async throws -> some IntentResult {
        #if EINGELAUFEN_APP
        if let tap { await LiveActivityIntentRunner.resolve(tap) }
        #endif
        return .result()
    }
}

/// Zulässiger Startweg ohne Vordergrund (F-07): Kurzbefehl oder Steuerelement im Kontrollzentrum. Zeigt die offenen
/// Zuordnungen als Live Activity, auch wenn eine frühere abgelaufen ist oder weggewischt wurde.
struct ShowOpenAssignmentsIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Offene Zuordnungen anzeigen"
    static let description = IntentDescription("Zeigt offene Zuordnungen als Live Activity auf dem Sperrbildschirm.")

    init() {}

    func perform() async throws -> some IntentResult {
        #if EINGELAUFEN_APP
        await LiveActivityIntentRunner.show()
        #endif
        return .result()
    }
}
