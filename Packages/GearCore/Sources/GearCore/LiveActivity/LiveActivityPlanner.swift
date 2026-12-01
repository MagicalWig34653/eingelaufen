import Foundation

// M7: Live Activity „Offene Zuordnungen“ (SPEC 7.3, ARCHITEKTUR 6.2, PLATTFORM F-07…F-09). Rein: der Kern entscheidet,
// was die Aktivität zeigt und ob sie startet, sich ändert oder endet; die App übersetzt das nur in ActivityKit-Aufrufe.
// Der Posteingang bleibt die Wahrheit: die Aktivität zeigt nur Zustand und trägt `(pendingID, proposalRevision)`.

/// Eine Taste der Live Activity (höchstens zwei, SPEC 7.3). Läuft als `LiveActivityIntent` im App-Prozess (F-08).
public struct LiveActivityButton: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// Vorschlag übernehmen; gilt nur für die angezeigte `proposalRevision` (T-10).
        case confirm
        /// Genau diese Ausrüstung wählen.
        case choose
    }

    public var kind: Kind
    public var gearIDs: [UUID]
    /// Name(n) der Ausrüstung, gekürzt. Keine Gesundheitswerte.
    public var title: String

    public init(kind: Kind, gearIDs: [UUID], title: String) {
        self.kind = kind
        self.gearIDs = gearIDs
        self.title = title
    }

    /// Dieselbe Aktion wie im Posteingang; der Reducer schützt vor veralteten und wiederholten Taps.
    public func action(proposalRevision: Int) -> InboxAction {
        switch kind {
        case .confirm: .confirm(proposalRevision: proposalRevision)
        case .choose: .choose(gear: gearIDs)
        }
    }

    /// Intent-Parameter sind einfache Werte: die Auswahl reist als kommagetrennte UUID-Liste.
    public static func parameter(for gearIDs: [UUID]) -> String { gearIDs.map(\.uuidString).joined(separator: ",") }

    /// `nil`, sobald ein Teil unlesbar ist (nie raten).
    public static func gearIDs(from parameter: String) -> [UUID]? {
        let parts = parameter.split(separator: ",").map { UUID(uuidString: String($0)) }
        guard !parts.isEmpty, !parts.contains(nil) else { return nil }
        return parts.compactMap { $0 }
    }
}

/// `ContentState` der Live Activity. Klein halten (F-09: 4 KB zusammen mit den Attributen).
public struct LiveActivityContent: Codable, Hashable, Sendable {
    /// Alle offenen Zuordnungen (kompakte Darstellung).
    public var openCount: Int
    /// Jüngste offene Zuordnung, auf die sich die Tasten beziehen.
    public var pendingID: UUID
    public var proposalRevision: Int
    public var sport: SportCategory
    public var startAt: Date
    public var durationSeconds: Double
    /// `nil` = nicht gemessen, nie `0`.
    public var distanceMeters: Double?
    public var buttons: [LiveActivityButton]
    /// Mehr als die Tasten zeigen (weitere Kandidaten oder weitere offene Einträge): „Weitere“ öffnet den Posteingang.
    public var hasMore: Bool

    public init(openCount: Int, pendingID: UUID, proposalRevision: Int, sport: SportCategory, startAt: Date,
                durationSeconds: Double, distanceMeters: Double?, buttons: [LiveActivityButton], hasMore: Bool) {
        self.openCount = openCount
        self.pendingID = pendingID
        self.proposalRevision = proposalRevision
        self.sport = sport
        self.startAt = startAt
        self.durationSeconds = durationSeconds
        self.distanceMeters = distanceMeters
        self.buttons = buttons
        self.hasMore = hasMore
    }
}

/// Was nach einem Abgleich mit der laufenden Aktivität zu tun ist.
public enum LiveActivityStep: Equatable, Sendable {
    case start(LiveActivityContent)
    case update(LiveActivityContent)
    /// Sofort entfernen: nichts mehr offen oder vom Nutzer abgeschaltet.
    case end
    case none
}

public enum LiveActivityPlanner {
    public static let maxButtons = 2
    public static let maxTitleLength = 32

    /// Inhalt für den aktuellen Posteingang oder `nil`, wenn nichts zu bestätigen oder zu wählen ist.
    public static func content(in dataset: GearDataset) -> LiveActivityContent? {
        let open = InboxQuery.open(in: dataset)
        // Wie bei den Mitteilungen: „Ohne Ausrüstung“ ohne Kandidaten stört nie (SPEC 6.2).
        guard let latest = open.first(where: { !$0.pending.proposedGearIDs.isEmpty || !$0.pending.candidateGearIDs.isEmpty })
        else { return nil }
        let names = Dictionary(dataset.gear.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        func button(_ kind: LiveActivityButton.Kind, _ ids: [UUID]) -> LiveActivityButton? {
            // Gelöschte Ausrüstung nie anbieten; eine Auswahl gilt nur vollständig.
            let titles = ids.compactMap { names[$0] }
            guard !ids.isEmpty, titles.count == ids.count else { return nil }
            return LiveActivityButton(kind: kind, gearIDs: ids, title: shortened(titles.joined(separator: ", ")))
        }

        let p = latest.pending
        var offered: [[UUID]]
        var buttons: [LiveActivityButton]
        if p.state != .unresolved, !p.proposedGearIDs.isEmpty {
            offered = [p.proposedGearIDs] + p.alternatives
            buttons = [button(.confirm, p.proposedGearIDs)].compactMap { $0 }
                + p.alternatives.compactMap { button(.choose, $0) }
        } else {
            offered = p.candidateGearIDs.map { [$0] }
            buttons = p.candidateGearIDs.compactMap { button(.choose, [$0]) }
        }
        offered = offered.filter { !$0.isEmpty }
        let more = offered.count > maxButtons || open.count > 1
        buttons = Array(buttons.prefix(maxButtons))
        return LiveActivityContent(openCount: open.count, pendingID: p.id, proposalRevision: p.proposalRevision,
                                   sport: SportCatalog.category(for: latest.activity.sportType), startAt: latest.activity.startAt,
                                   durationSeconds: latest.activity.durationSeconds, distanceMeters: latest.activity.distanceMeters,
                                   buttons: buttons, hasMore: more)
    }

    /// Start nur, wo das System ihn erlaubt (`mayStart`: Vordergrund oder `LiveActivityIntent`, F-07) und Live Activities
    /// eingeschaltet sind. `shown`: Einträge, die schon eine Aktivität hatten (abgelaufen oder weggewischt); für sie startet
    /// keine neue, außer der Nutzer verlangt es ausdrücklich (`explicit`, Kurzbefehl/Steuerelement).
    public static func step(desired: LiveActivityContent?, running: LiveActivityContent?, enabled: Bool, mayStart: Bool,
                            shown: Set<UUID>, explicit: Bool = false) -> LiveActivityStep {
        guard let desired, enabled else { return running == nil ? .none : .end }
        if let running { return running == desired ? .none : .update(desired) }
        guard mayStart, explicit || !shown.contains(desired.pendingID) else { return .none }
        return .start(desired)
    }

    /// Merkliste nach einem Abgleich: nur noch offene Einträge, plus der gerade gezeigte.
    public static func remember(shown: Set<UUID>, showing: LiveActivityContent?, in dataset: GearDataset) -> Set<UUID> {
        let open = Set(InboxQuery.open(in: dataset).map(\.pending.id))
        var next = shown.intersection(open)
        if let showing { next.insert(showing.pendingID) }
        return next
    }

    static func shortened(_ text: String) -> String {
        text.count <= maxTitleLength ? text : String(text.prefix(maxTitleLength - 1)).trimmingCharacters(in: .whitespaces) + "…"
    }
}
