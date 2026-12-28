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

    /// Why nothing can be said yet, asking only for what the sport counts.
    static func missingLimitQuestion(_ category: SportCategory) -> String {
        category.typicalMetrics.contains(.distance)
            ? String(localized: "Leg fest, nach wie vielen Kilometern du prüfen willst.")
            : String(localized: "Leg fest, nach wie vielen Nutzungen oder Stunden du prüfen willst.")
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

    /// Short form on a part tile: what to do, or how much is left of the own limit.
    static func short(_ standing: LimitStanding?) -> String {
        guard let standing else { return String(localized: "Nicht beurteilbar") }
        guard case let .interval(interval) = standing.source else {
            return standing.state == .due ? String(localized: "Prüfen") : String(localized: "Kein Hinweis fällig")
        }
        if standing.state == .due {
            return interval.rule.kind == .lubricated ? String(localized: "Schmieren") : String(localized: "Prüfen")
        }
        switch interval.value {
        case .noData: return String(localized: "Nicht beurteilbar")
        case let .measured(value, complete):
            let left = String(localized: "in \(amount(max(0, interval.rule.intervalValue - value), interval.rule.metric))")
            return complete ? left : left + " " + String(localized: "(unvollständig)")
        case let .estimate(value, _):
            let left = String(localized: "in \(amount(max(0, interval.rule.intervalValue - value), interval.rule.metric))")
            return left + " " + String(localized: "(Schätzung)")
        }
    }

    /// Line under a bike: how many parts ask for a check, and never "fine" while one cannot be judged (T-09).
    static func parts(_ standings: [LimitStanding?]) -> String {
        let count = standings.count
        if count == 0 { return String(localized: "Noch keine Teile") }
        let due = standings.compactMap { $0 }.filter { $0.state >= .dueSoon }.count
        if due > 0 { return due == 1 ? String(localized: "1 Teil prüfen") : String(localized: "\(due) Teile prüfen") }
        let unknown = standings.filter { $0 == nil }.count
        if unknown == count { return String(localized: "Nicht beurteilbar") }
        if unknown > 0 { return String(localized: "\(count) Teile, \(unknown) nicht beurteilbar") }
        return count == 1 ? String(localized: "1 Teil, kein Hinweis fällig") : String(localized: "\(count) Teile, kein Hinweis fällig")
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
