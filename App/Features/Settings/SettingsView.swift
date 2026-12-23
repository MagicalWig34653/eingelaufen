import SwiftData
import SwiftUI

/// Einstellungen (SPEC S08), Stand M8: Apple Health mit Import-Status, Zuordnung, Mitteilungen, Daten (Backup, Löschen), Datenschutz-Hinweis, Über.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        return v
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        LogoMark().frame(width: 64, height: 64)
                        ScreenHeadline(text: "Einstellungen")
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                HealthSettingsSection()
                AssignmentSettingsSection()
                NotificationSettingsSection()
                DataSettingsSection()
                Section {
                    LabeledContent("Version", value: version)
                } header: {
                    SectionTitle("Über Eingelaufen")
                } footer: {
                    Text("Alle Daten bleiben auf diesem Gerät. Kein Konto, kein Server, kein Tracking.")
                        .foregroundStyle(Theme.muted)
                }
                .panelRows()
            }
            .paperList()
            .healthErrorAlert()
            .navigationTitle("Einstellungen")
            .headlineInContent()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() }.accessibilityIdentifier("settingsDone") }
            }
        }
        // An anderer Ansicht als der Health-Hinweis: zwei `alert` an derselben verdrängen sich.
        .errorAlert(\.importError)
    }
}
