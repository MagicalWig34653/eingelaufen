import GearCore
import SwiftData
import SwiftUI
import UIKit
import UserNotifications

/// Einmal je Prozess: Speicher und Modell, gemeinsam für App-Delegate (Hintergrundstart) und Oberfläche.
@MainActor
enum AppEnvironment {
    static let arguments = ProcessInfo.processInfo.arguments

    static func value(of flag: String) -> String? {
        arguments.firstIndex(of: flag).flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
    }

    static let container: ModelContainer = {
        do {
            // Tests und UI-Tests starten mit -EingelaufenInMemory: nichts berührt den echten Speicher.
            return try Stores.makeContainer(inMemory: arguments.contains("-EingelaufenInMemory"))
        } catch {
            fatalError("Eingelaufen: Speicher kann nicht geöffnet werden: \(error)")
        }
    }()

    static let model: AppModel = {
        #if DEBUG
        // Tests berühren auch HealthKit nie.
        // `-UITestHealth` on the real store: the new-iPhone test needs files on disk and still no HealthKit.
        if arguments.contains("-EingelaufenInMemory") || value(of: "-UITestHealth") != nil {
            // Live Activities nur mit `-UITestLiveActivities` echt (sonst blieben sie nach fremden Tests stehen).
            return AppModel(container: container, healthSource: DebugHealthSource.scenario(value(of: "-UITestHealth")),
                            notificationCenter: notificationCenter,
                            liveActivityClient: arguments.contains("-UITestLiveActivities")
                                ? SystemLiveActivityClient() : DisabledLiveActivityClient())
        }
        #endif
        return AppModel(container: container, liveActivityClient: SystemLiveActivityClient(), liveActivityMemory: FileShownStore())
    }()

    #if DEBUG
    /// UI-Tests: echte Mitteilungszentrale nur mit `-UITestNotifications`, sonst still (keine Systemdialoge in fremden Tests).
    static var notificationCenter: any NotificationCenterClient {
        guard arguments.contains("-EingelaufenInMemory") || value(of: "-UITestHealth") != nil else { return SystemNotificationCenter() }
        if arguments.contains("-UITestNotificationSwitch") { return SwitchableNotificationCenter() }
        guard arguments.contains("-UITestNotifications") else { return SilentNotificationCenter() }
        return SystemNotificationCenter(testDelay: value(of: "-UITestNotificationDelay").flatMap(TimeInterval.init))
    }
    #else
    static var notificationCenter: any NotificationCenterClient { SystemNotificationCenter() }
    #endif
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    /// Beobachter bei **jedem** Start registrieren, auch wenn HealthKit die App im Hintergrund weckt (F-02).
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Delegate und Kategorien so früh wie möglich, sonst gehen Aktionen verloren (PLATTFORM C).
        UNUserNotificationCenter.current().delegate = self
        SystemNotificationCenter.registerCategories()
        Task { await AppEnvironment.model.startHealth() }
        return true
    }

    func applicationProtectedDataDidBecomeAvailable(_ application: UIApplication) {
        Task { await AppEnvironment.model.retryHealthIfPending() }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    /// Aktion oder Tippen: im Hintergrund (Bestätigen, Später) oder im Vordergrund (Auswählen, Prüfen).
    /// Bewusst die Completion-Handler-Variante: UIKit verlangt den Aufruf auf dem Hauptthread; die `async`-Variante
    /// rief ihn von einem Hintergrundthread auf und die App stürzte ab (Befund 27.11., `NotificationUITests`).
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping @Sendable () -> Void) {
        let content = response.notification.request.content
        let action = response.actionIdentifier
        let category = content.categoryIdentifier
        var info: [String: String] = [:]
        for (key, value) in content.userInfo { if let k = key as? String, let v = value as? String { info[k] = v } }
        Task { @MainActor [info] in
            await AppEnvironment.model.handleNotification(actionIdentifier: action, categoryIdentifier: category, userInfo: info)
            completionHandler()
        }
    }

    /// Auch bei offener App sichtbar (der Posteingang bleibt die Wahrheit).
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}

@main
struct EingelaufenApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var ready = false

    var body: some Scene {
        WindowGroup {
            Group {
                if ready { RootView() } else { ProgressView().task { await prepare() } }
            }
            .environment(AppEnvironment.model)
            #if DEBUG
            .overlay(alignment: .bottomLeading) {
                if AppEnvironment.arguments.contains("-UITestHangMonitor") { HangMonitorLabel() }
            }
            #endif
        }
        .modelContainer(AppEnvironment.container)
        // Konsistenzabgleich bei jedem Wechsel in den Vordergrund (SPEC 6.1 Punkt 5).
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await AppEnvironment.model.startHealth()
                    // Zeitabhängiges (Wartung nach Kalender, Ende der Ruhezeit) bei jedem Öffnen neu abgleichen.
                    await AppEnvironment.model.refreshNotifications(requestPermission: true)
                    // Vordergrund: einziger Startweg ohne Intent (F-07).
                    await AppEnvironment.model.refreshLiveActivity()
                }
            }
        }
    }

    private func prepare() async {
        #if DEBUG
        if AppEnvironment.arguments.contains("-UITestHangMonitor") { _ = HangMonitor.shared }
        if let fixture = AppEnvironment.value(of: "-UITestFixture") {
            await Fixtures.apply(fixture, to: AppEnvironment.model.persistence)
        }
        // Stellt den Kaltstart nach: Antwort auf eine Mitteilung, bevor die Oberfläche steht.
        if AppEnvironment.value(of: "-UITestNotificationTap") == "inbox" {
            await AppEnvironment.model.handleNotification(actionIdentifier: UNNotificationDefaultActionIdentifier,
                                                          categoryIdentifier: "inboxSummary", userInfo: [:])
        }
        #endif
        ready = true
        // A restored iPhone has not been asked for Health access yet; without the question nothing new is read there.
        // Where it was asked before, iOS answers without a dialog.
        if await AppEnvironment.model.healthChoice() == .connected, await AppEnvironment.model.requestHealthAccess() {
            await AppEnvironment.model.startHealth()
        }
        await AppEnvironment.model.refreshNotifications(requestPermission: true)
        await AppEnvironment.model.refreshLiveActivity()
    }
}
