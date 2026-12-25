import GearCore
import SwiftData
import SwiftUI

/// Wartung im Ausrüstungsdetail (SPEC S04/S07): Schnellaktionsleiste (alle 7 Typen, Speichern ohne Formular),
/// drei getrennte Statusarten (Intervall, Messwert, Prognose als Schätzung), Regeln, Verlauf.
struct MaintenanceSection: View {
    let gearID: UUID
    let isArchived: Bool
    /// False while the page already offers "Grenze festlegen" further up.
    let offersFirstRule: Bool
    let components: [(id: UUID, name: String)]
    @Binding var componentSheet: ComponentSheet?
    @Binding var form: MaintenanceFormKind?
    @Binding var ruleSheet: RuleSheet?
    @Binding var partDialog: Bool
    @Environment(AppModel.self) private var model
    @Query private var events: [MaintenanceEventEntity]
    @Query private var rules: [MaintenanceRuleEntity]
    @Query private var ledger: [LedgerEntryEntity]
    @Query private var installations: [InstallationEntity]
    @Query private var gearRows: [GearEntity]

    init(gearID: UUID, isArchived: Bool, offersFirstRule: Bool, components: [(id: UUID, name: String)], componentSheet: Binding<ComponentSheet?>,
         form: Binding<MaintenanceFormKind?>, ruleSheet: Binding<RuleSheet?>, partDialog: Binding<Bool>) {
        self.gearID = gearID
        self.isArchived = isArchived
        self.offersFirstRule = offersFirstRule
        self.components = components
        _componentSheet = componentSheet
        _form = form
        _ruleSheet = ruleSheet
        _partDialog = partDialog
        _events = Query(filter: #Predicate { $0.gearID == gearID }, sort: \.performedAt, order: .reverse)
        _rules = Query(filter: #Predicate { $0.gearID == gearID })
        _ledger = Query(filter: #Predicate { $0.gearID == gearID })
        _gearRows = Query(filter: #Predicate { $0.id == gearID })
    }

    private var report: GearMaintenanceReport {
        MaintenanceEvaluator.report(gearID: gearID, rules: rules.map(\.value), events: events.map(\.value), entries: ledger.map(\.value),
                                    installations: installations.map(\.value), gear: gearRows.map(\.value), now: Date())
    }

    var body: some View {
        let report = report
        VStack(alignment: .leading, spacing: 10) {
            PageSectionTitle("Wartung")
            quickBar
            let sorted = rules.sorted { $0.id.uuidString < $1.id.uuidString }
            if !sorted.isEmpty || report.measurement != nil || report.forecast != nil {
                Card {
                    ForEach(sorted, id: \.id) { rule in
                        ruleRow(rule.value, report: report)
                        if rule.id != sorted.last?.id { Divider() }
                    }
                    if let m = report.measurement { Divider(); measurementRow(m).padding(.vertical, 10) }
                    if let f = report.forecast {
                        Divider()
                        Label("Schätzung: bei bisherigem Nutzungsverlauf in etwa \(f.estimatedDaysUntilDue) Tagen prüfen (Basis: \(f.basisDays) Tage).",
                              systemImage: "chart.line.uptrend.xyaxis")
                            .font(.footnote)
                            .padding(.vertical, 10)
                            .accessibilityIdentifier("forecastStatus")
                    }
                }
            }
            if offersFirstRule {
                Button("Regel hinzufügen") { ruleSheet = .new }
                    .buttonStyle(PillButtonStyle(filled: false))
                    .disabled(isArchived)
                    .accessibilityIdentifier("ruleAdd")
            }
            if !events.isEmpty {
                PageSectionTitle("Wartungen")
                Card {
                    let shown = Array(events.prefix(8))
                    ForEach(shown, id: \.id) { event in
                        eventRow(event.value).padding(.vertical, 11)
                        if event.id != shown.last?.id { Divider() }
                    }
                }
            }
        }
    }

    private var quickBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(QuickAction.allCases, id: \.self) { action in
                    Button { perform(action) } label: {
                        Label(DisplayNames.name(for: action), systemImage: DisplayNames.symbol(for: action))
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 15)
                            .frame(minHeight: 44)
                            .background(Theme.panel, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isArchived)
                    .opacity(isArchived ? 0.4 : 1)
                    .accessibilityIdentifier("quick.\(action.rawValue)")
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.horizontal, -16)
    }

    private func perform(_ action: QuickAction) {
        switch action {
        case .cleaned, .lubricated, .repaired:
            // Ein Tipp speichert sofort, ohne Formular (SPEC S07).
            Task { await model.run(.recordMaintenance(MaintenanceInput(gearID: gearID, kind: action.kinds[0]))) }
        case .inspected: form = MaintenanceFormKind(kind: .inspected)
        case .wearMeasured: form = MaintenanceFormKind(kind: .wearMeasured)
        case .custom: form = MaintenanceFormKind(kind: .custom)
        case .partChange: partDialog = true
        }
    }

    @ViewBuilder
    private func ruleRow(_ rule: MaintenanceRule, report: GearMaintenanceReport) -> some View {
        Button { ruleSheet = RuleSheet(rule: rule) } label: {
            VStack(alignment: .leading, spacing: 2) {
                if rule.kind == .wearMeasured {
                    Text(DisplayNames.limitText(rule.intervalValue)).font(.body)
                    Text(rule.enabled ? String(localized: "Regel aktiv") : String(localized: "Regel aus")).font(.footnote).foregroundStyle(Theme.muted)
                } else if !rule.enabled {
                    Text("\(DisplayNames.name(for: rule.kind)): alle \(DisplayNames.plain(rule.intervalValue, rule.metric))")
                    Text("Regel aus").font(.footnote).foregroundStyle(Theme.muted)
                } else if let status = report.intervals.first(where: { $0.rule.id == rule.id }) {
                    let style = DisplayNames.statusStyle(for: status.state)
                    Label {
                        Text(DisplayNames.summary(status))
                    } icon: {
                        Image(systemName: style.symbol).foregroundStyle(style.color)
                    }
                } else {
                    Text(DisplayNames.name(for: rule.kind))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .multilineTextAlignment(.leading)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(rule.kind == .wearMeasured ? "ruleLimit" : "ruleStatus.\(rule.kind.rawValue)")
    }

    private func measurementRow(_ m: MeasurementStatus) -> some View {
        var text = String(localized: "Zuletzt gemessen: \(DisplayNames.number(m.value)) am \(DisplayNames.day(m.measuredAt))")
        switch m.state {
        case .noLimit: break
        case .withinLimit: text += " · " + String(localized: "Grenze \(DisplayNames.number(m.limit ?? 0)): im Rahmen")
        case .limitReached: text += " · " + String(localized: "Grenze \(DisplayNames.number(m.limit ?? 0)) erreicht: Prüfen")
        }
        let reached = m.state == .limitReached
        let style = DisplayNames.statusStyle(for: reached ? .due : .belowInterval)
        return Label {
            Text(text)
        } icon: {
            Image(systemName: reached ? style.symbol : "ruler").foregroundStyle(reached ? style.color : Theme.muted)
        }
        .accessibilityIdentifier("measurementStatus")
    }

    private func eventRow(_ e: MaintenanceEvent) -> some View {
        var parts = [DisplayNames.name(for: e.kind), DisplayNames.day(e.performedAt)]
        if let m = e.measurement { parts.append(DisplayNames.number(m)) }
        if let c = e.costMinor { parts.append(DisplayNames.cost(minor: c)) }
        if let n = e.notes { parts.append(n) }
        return Text(parts.joined(separator: " · "))
            .accessibilityIdentifier("maintenanceEvent.\(e.kind.rawValue)")
    }
}

struct MaintenanceFormKind: Identifiable {
    let kind: MaintenanceKind
    var id: String { kind.rawValue }
}

struct RuleSheet: Identifiable {
    var rule: MaintenanceRule?
    var id: String { rule?.id.uuidString ?? "new" }
    static let new = RuleSheet(rule: nil)
}
