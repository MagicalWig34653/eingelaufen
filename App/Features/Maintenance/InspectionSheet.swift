import GearCore
import SwiftData
import SwiftUI

/// "Geprüft": records the check and asks after how many more kilometres the next one is due.
/// The lane and the profile keep counting from the start of the part; only a new part starts at zero.
struct InspectionSheet: View {
    let gearID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var rules: [MaintenanceRuleEntity]
    @Query private var ledger: [LedgerEntryEntity]
    @State private var text = ""
    @State private var loaded = false
    @State private var saving = false
    @FocusState private var focused: Bool

    private static let step = 50.0

    init(gearID: UUID) {
        self.gearID = gearID
        _rules = Query(filter: #Predicate { $0.gearID == gearID })
        _ledger = Query(filter: #Predicate { $0.gearID == gearID })
    }

    private var currentStepMeters: Double? {
        let all: [MaintenanceRule] = rules.map { $0.value }
        let checks = all.filter { $0.kind == MaintenanceKind.inspected && $0.metric == UsageMetricKind.distance }
        let first: MaintenanceRule? = checks.min { $0.id.uuidString < $1.id.uuidString }
        return first?.intervalValue
    }
    private var trimmed: String { text.trimmingCharacters(in: .whitespaces) }
    private var kilometres: Double? { ManualActivityView.number(trimmed).flatMap { $0 > 0 ? $0 : nil } }
    private var canSave: Bool { !saving && (trimmed.isEmpty || kilometres != nil) }

    private var hint: String {
        if let kilometres {
            let total = UsageQuery(entries: ledger.map(\.value), installations: []).lifetime(of: gearID).distanceMeters
            guard case let .measured(meters, _) = total else { return String(localized: "Gezählt wird ab dieser Prüfung.") }
            return String(localized: "Dann wieder bei \(DisplayNames.lengthText(meters + kilometres * 1_000)).")
        }
        if !trimmed.isEmpty { return String(localized: "Bitte gib eine Zahl über 0 ein.") }
        return currentStepMeters == nil
            ? String(localized: "Ohne Angabe wird nur die Prüfung eingetragen.")
            : String(localized: "Ohne Angabe bleibt dein bisheriger Abstand.")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Nächste Prüfung in").font(.subheadline).foregroundStyle(Theme.muted)
                            HStack(spacing: 12) {
                                stepButton("minus", label: "Weniger", by: -Self.step, id: "inspectionLess")
                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    TextField("–", text: $text)
                                        .keyboardType(.decimalPad)
                                        .focused($focused)
                                        .multilineTextAlignment(.trailing)
                                        .displayFont(32, relativeTo: .largeTitle, maximum: 44)
                                        .accessibilityLabel("Nächste Prüfung in Kilometern")
                                        .accessibilityIdentifier("inspectionDistance")
                                    Text("km").foregroundStyle(Theme.muted)
                                }
                                stepButton("plus", label: "Mehr", by: Self.step, id: "inspectionMore")
                            }
                        }
                        .padding(.vertical, 12)
                    }
                    Text(hint)
                        .foregroundStyle(Theme.muted)
                        .accessibilityIdentifier("inspectionHint")
                    Button("Eintragen") { save() }
                        .buttonStyle(PillButtonStyle(filled: true))
                        .disabled(!canSave)
                        .accessibilityIdentifier("inspectionSave")
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .foregroundStyle(Theme.text)
            .navigationTitle("Geprüft")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() }.accessibilityIdentifier("inspectionCancel") }
            }
            .keyboardDoneButton($focused)
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .onAppear {
            guard !loaded else { return }
            loaded = true
            text = currentStepMeters.map { DisplayNames.inputNumber($0 / 1_000) } ?? ""
        }
    }

    private func stepButton(_ symbol: String, label: LocalizedStringKey, by delta: Double, id: String) -> some View {
        Button {
            focused = false
            let next = (kilometres ?? 0) + delta
            if next > 0 { text = DisplayNames.inputNumber(next) }
        } label: {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.accessibility1) // the symbol stays inside its circle
                .frame(width: 48, height: 48)
                .background(Theme.background, in: Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.accent)
        .disabled((kilometres ?? 0) + delta <= 0)
        .opacity((kilometres ?? 0) + delta <= 0 ? 0.35 : 1)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    private func save() {
        saving = true
        let input = MaintenanceInput(gearID: gearID, kind: .inspected, nextCheckMeters: kilometres.map { $0 * 1_000 })
        Task { if await model.run(.recordMaintenance(input)) != nil { dismiss() } else { saving = false } }
    }
}
