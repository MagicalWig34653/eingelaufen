#if DEBUG
import Foundation
import os

/// UI-Test (`-UITestHoldInboxPaging`, nur Debug): hält das Nachladen im Posteingang an, bis der Test es freigibt. So
/// bleibt die Zeile „Noch N ältere Aktivitäten“ stehen. Ohne Freigabe endet das Warten nach zwei Minuten.
@MainActor
enum InboxPagingHold {
    static let releaseName = "de.linolaske.eingelaufen.uitest.releasePaging"
    private nonisolated static let released = OSAllocatedUnfairLock(initialState: false)
    private static var observing = false

    /// `true`: Das Nachladen ist zurückgestellt und läuft nach der Freigabe.
    static func postpone(_ load: @escaping @MainActor () -> Void) -> Bool {
        guard AppEnvironment.arguments.contains("-UITestHoldInboxPaging"), !released.withLock({ $0 }) else { return false }
        if !observing {
            observing = true
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in
                InboxPagingHold.released.withLock { $0 = true }
            }, releaseName as CFString, nil, .deliverImmediately)
        }
        Task {
            let deadline = ContinuousClock.now + .seconds(120)
            while !released.withLock({ $0 }) && ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(100))
            }
            load()
        }
        return true
    }
}
#endif
