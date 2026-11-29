#if DEBUG
import Foundation
import os

/// UI-Test (`-UITestNotificationSwitch`): jede Umschaltung des Tests geht einen Schritt weiter (erlaubt → in den
/// iOS-Einstellungen aus → erlaubt → noch nie gefragt → erlaubt), wie ein Wechsel in den Einstellungen. Zeigt nie etwas an.
struct SwitchableNotificationCenter: NotificationCenterClient {
    /// Darwin-Mitteilung, mit der der UI-Test (anderer Prozess, gleicher Simulator) umschaltet.
    static let switchName = "de.linolaske.eingelaufen.uitest.switchNotifications"
    private static let switches = OSAllocatedUnfairLock(initialState: 0)

    init() {
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in
            SwitchableNotificationCenter.switches.withLock { $0 += 1 }
        }, Self.switchName as CFString, nil, .deliverImmediately)
    }

    func authorization() async -> NotificationAuthorization {
        let steps: [NotificationAuthorization] = [.authorized, .denied, .authorized, .notDetermined, .authorized]
        return steps[min(Self.switches.withLock { $0 }, steps.count - 1)]
    }
    func requestAuthorization() async -> Bool { await authorization() == .authorized }
    func identifiers() async -> Set<String> { [] }
    func add(_ request: NotificationRequestValue) async throws {}
    func remove(_ identifiers: [String]) async {}
}
#endif
