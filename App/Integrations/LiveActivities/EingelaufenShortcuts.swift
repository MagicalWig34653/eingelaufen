import AppIntents

/// Kurzbefehl „Offene Zuordnungen anzeigen“: zweiter zulässiger Startweg der Live Activity neben dem Vordergrund
/// (PLATTFORM F-07, Spike S-2).
struct EingelaufenShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: ShowOpenAssignmentsIntent(),
                    phrases: ["Offene Zuordnungen in \(.applicationName) anzeigen", "\(.applicationName) Zuordnungen"],
                    shortTitle: "Offene Zuordnungen", systemImageName: "bicycle")
    }
}
