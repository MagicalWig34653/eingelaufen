import Foundation

// Schnellaktionen und Wartungsereignis (SPEC 8.1, S07): Wartung ohne Formularzwang.

/// Die sieben Ereignistypen der Spec (8.1). „Teil eingebaut/ausgebaut/ersetzt“ ist ein Typ mit drei Ausprägungen.
public enum QuickAction: String, CaseIterable, Sendable {
    case cleaned, lubricated, inspected, wearMeasured, partChange, repaired, custom

    /// Die Ereignistypen hinter der Aktion.
    public var kinds: [MaintenanceKind] {
        switch self {
        case .cleaned: [.cleaned]
        case .lubricated: [.lubricated]
        case .inspected: [.inspected]
        case .wearMeasured: [.wearMeasured]
        case .partChange: [.partInstalled, .partRemoved, .partReplaced]
        case .repaired: [.repaired]
        case .custom: [.custom]
        }
    }

    /// `true`: one tap saves without a form (SPEC S07). A check asks for the next distance, a measurement needs a value,
    /// a custom entry a name, and a part change runs through the component flow.
    public var savesImmediately: Bool {
        switch self {
        case .cleaned, .lubricated, .repaired: true
        case .inspected, .wearMeasured, .partChange, .custom: false
        }
    }
}

public extension MaintenanceKind {
    /// Entries written by a part change follow their mounting; all others can be edited and deleted.
    var isEditable: Bool { !QuickAction.partChange.kinds.contains(self) }
}

public enum MaintenanceEntryError: Error, Equatable, Sendable {
    case performedInFuture, negativeCost, invalidMeasurement, measurementRequired, noteRequired
}

public enum MaintenanceEntry {
    /// Toleranz für Uhrenabweichung; „später heute“ ist keine Wartung, die schon stattgefunden hat.
    private static let clockTolerance: TimeInterval = 300

    /// Rules to store after a check with "next check in `distanceMeters`": every distance check rule of the gear takes
    /// that step (and is switched on); without one, a new rule. Empty for a distance that is not a positive number.
    public static func nextCheckRules(gearID: UUID, distanceMeters: Double, rules: [MaintenanceRule],
                                      newRuleID: UUID) -> [MaintenanceRule] {
        guard distanceMeters.isFinite, distanceMeters > 0 else { return [] }
        let own = rules.filter { $0.gearID == gearID && $0.kind == .inspected && $0.metric == .distance }
        guard !own.isEmpty else {
            return [MaintenanceRule(id: newRuleID, gearID: gearID, kind: .inspected, metric: .distance, intervalValue: distanceMeters)]
        }
        return own.map { rule in
            var next = rule
            next.intervalValue = distanceMeters
            next.warningLeadValue = rule.warningLeadValue.map { min($0, distanceMeters) }
            next.enabled = true
            return next
        }
    }

    /// Prüft die Eingaben und erzeugt das Ereignis. Datum = `now`, wenn nicht angegeben. Fehlende Werte bleiben `nil`.
    public static func make(kind: MaintenanceKind, gearID: UUID, performedAt: Date?, now: Date,
                            measurement: Double? = nil, costMinor: Int? = nil, notes: String? = nil,
                            id: UUID = UUID()) throws -> MaintenanceEvent {
        let date = performedAt ?? now
        guard date <= now.addingTimeInterval(clockTolerance) else { throw MaintenanceEntryError.performedInFuture }
        if let costMinor, costMinor < 0 { throw MaintenanceEntryError.negativeCost }
        if let measurement, !(measurement.isFinite && measurement >= 0) { throw MaintenanceEntryError.invalidMeasurement }
        let note = notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNote = (note?.isEmpty ?? true) ? nil : note
        if kind == .wearMeasured, measurement == nil { throw MaintenanceEntryError.measurementRequired }
        if kind == .custom, cleanNote == nil { throw MaintenanceEntryError.noteRequired }
        return MaintenanceEvent(id: id, gearID: gearID, kind: kind, performedAt: date,
                                measurement: measurement, costMinor: costMinor, notes: cleanNote)
    }
}
