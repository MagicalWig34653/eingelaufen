import Foundation
import GearCore

/// Words for a standing on the track. Status is always said in text, never by colour alone.
enum LimitTexts {
    static func status(_ standing: LimitStanding) -> String {
        guard case let .interval(interval) = standing.source else {
            return standing.state == .due
                ? String(localized: "Messgrenze erreicht: Prüfen")
                : String(localized: "Kein Hinweis fällig, Messwert unter deiner Grenze")
        }
        let value: Double, note: String
        switch interval.value {
        case .noData: return String(localized: "Nicht beurteilbar")
        case let .measured(v, complete):
            value = v
            note = complete ? "" : " " + String(localized: "(unvollständig)")
        case let .estimate(v, _):
            value = v
            note = " " + String(localized: "(Schätzung)")
        }
        let metric = interval.rule.metric, limit = interval.rule.intervalValue
        let lube = interval.rule.kind == .lubricated
        let remaining = amount(max(0, limit - value), metric)
        switch standing.state {
        case .due where lube:
            let since = amount(value, metric)
            return (interval.baseline == .sinceTracking
                ? String(localized: "Schmieren, \(since) seit Beginn der Erfassung")
                : String(localized: "Schmieren, \(since) seit dem letzten Mal")) + note
        case .due:
            return value > limit
                ? String(localized: "Prüfen, \(amount(value - limit, metric)) über deiner Grenze") + note
                : String(localized: "Prüfen, Grenze erreicht") + note
        case .dueSoon:
            return (lube ? String(localized: "Bald schmieren, noch \(remaining)")
                         : String(localized: "Bald prüfen, noch \(remaining)")) + note
        case .belowInterval:
            return String(localized: "Kein Hinweis fällig, noch \(remaining)") + note
        case .unknown:
            return String(localized: "Nicht beurteilbar")
        }
    }

    /// Headline of the overview for the most urgent standing, e.g. "Rennrad, Kette: schmieren".
    static func headline(name: String, standing: LimitStanding) -> String {
        var lube = false
        if case let .interval(interval) = standing.source { lube = interval.rule.kind == .lubricated }
        return switch (standing.state == .due, lube) {
        case (true, true): String(localized: "\(name): schmieren")
        case (true, false): String(localized: "\(name): prüfen")
        case (false, true): String(localized: "\(name): bald schmieren")
        case (false, false): String(localized: "\(name): bald prüfen")
        }
    }

    static func amount(_ value: Double, _ metric: UsageMetricKind) -> String {
        switch metric {
        case .distance: DisplayNames.lengthText(value)
        case .duration: DisplayNames.durationText(value)
        case .uses: Int(value) == 1 ? String(localized: "1 Nutzung") : String(localized: "\(Int(value)) Nutzungen")
        case .calendarAge: Int(value) == 1 ? String(localized: "1 Tag") : String(localized: "\(Int(value)) Tage")
        }
    }
}
