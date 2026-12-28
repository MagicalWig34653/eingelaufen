import GearCore
import SwiftData
import SwiftUI

/// Einstellungen > Apple Health (SPEC S08, ARCHITEKTUR 8): verbinden, Zeitraum, Import-Status, jetzt abgleichen.
struct HealthSettingsSection: View {
    @Environment(AppModel.self) private var model
    @Query private var settings: [AppSettingsEntity]
    @Query private var cursors: [ImportCursorEntity]
    @Environment(\.modelContext) private var modelContext
    @State private var chosen = ImportWindow.standard
    @State private var busy = false

    private var isConnected: Bool { settings.first?.healthChoiceRaw == HealthChoice.connected.rawValue }

    private var window: ImportWindow {
        guard isConnected, let days = settings.first?.importWindowDays else { return chosen }
        return ImportWindow(days: days == 0 ? nil : days)
    }

    /// Counted, not loaded: there can be thousands. A new sync changes `cursors`, which counts again.
    private var importedCount: Int {
        (try? modelContext.fetchCount(FetchDescriptor<ActivityEntity>(
            predicate: #Predicate { $0.sourceRaw == "healthKit" && $0.deletedAt == nil }))) ?? 0
    }

    private var status: ImportStatus {
        let cursor = cursors.first
        let state = ImportState(isEnabled: isConnected, lastSuccessAt: cursor?.lastSuccessAt,
                                lastFailure: cursor?.lastError.flatMap(ImportFailure.init(rawValue:)))
        return ImportStatus.evaluate(state, workoutCount: importedCount)
    }

    var body: some View {
        Section {
            LabeledContent("Status", value: HealthTexts.title(status))
                .accessibilityIdentifier("healthStatus")
            if let hint = HealthTexts.hint(status) {
                Text(hint).font(.footnote).foregroundStyle(Theme.muted)
            }
            if isConnected {
                LabeledContent("Letzter Abgleich",
                               value: cursors.first?.lastSuccessAt?.formatted(date: .abbreviated, time: .shortened)
                                   ?? String(localized: "Noch keiner"))
                LabeledContent("Importierte Trainings", value: "\(importedCount)")
            }
            Picker("Zeitraum", selection: Binding(get: { window }, set: { select($0) })) {
                ForEach(ImportWindow.allCases, id: \.self) { Text(HealthTexts.window($0)).tag($0) }
            }
            .wrappingPicker()
            .disabled(busy)
            .accessibilityIdentifier("healthWindow")
            if isConnected {
                Button("Jetzt abgleichen") { perform { await model.syncHealth() } }
                    .disabled(busy).accessibilityIdentifier("healthSync")
            } else {
                Button("Mit Apple Health verbinden") { perform { await model.connectHealth(chosen) } }
                    .disabled(busy).accessibilityIdentifier("healthConnect")
            }
        } header: {
            SectionTitle("Apple Health")
        } footer: {
            Text("Eingelaufen liest nur Trainings und schreibt nichts nach Health. Wann neue Trainings im Hintergrund ankommen, entscheidet iOS.")
                .foregroundStyle(Theme.muted)
        }
        .panelRows()
    }

    private func select(_ new: ImportWindow) {
        chosen = new
        if isConnected && new != window { perform { await model.connectHealth(new) } }
    }

    private func perform(_ work: @escaping @MainActor () async -> some Sendable) {
        busy = true
        Task {
            _ = await work()
            busy = false
        }
    }
}

extension View {
    /// Zeigt `AppModel.healthError` in der Ansicht, die verbunden hat.
    func healthErrorAlert() -> some View { errorAlert(\.healthError) }

    /// Hinweis zu einem Meldungsfeld des Modells, in genau dieser Ansicht (auch im Blatt).
    func errorAlert(_ field: ReferenceWritableKeyPath<AppModel, String?>) -> some View {
        modifier(ModelErrorAlert(field: field))
    }
}

private struct ModelErrorAlert: ViewModifier {
    let field: ReferenceWritableKeyPath<AppModel, String?>
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content.alert("Hinweis", isPresented: Binding(get: { model[keyPath: field] != nil },
                                                      set: { if !$0 { model[keyPath: field] = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model[keyPath: field] ?? "")
        }
    }
}
