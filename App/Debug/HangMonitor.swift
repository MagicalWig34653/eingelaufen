#if DEBUG
import Observation
import SwiftUI
import os

/// Messung für die UI-Tests (Karte 91BB6798, `-UITestHangMonitor`, nur Debug): längste Zeit, in der der Hauptthread
/// zwischen zwei Darwin-Mitteilungen des Tests nicht reagiert hat. Gemessen wird nur in diesem Fenster, damit die
/// Abfragen von XCUITest selbst (laufen auf dem Hauptthread der App) nicht mitzählen.
@MainActor @Observable
final class HangMonitor {
    static let shared = HangMonitor()
    nonisolated static let startName = "de.linolaske.eingelaufen.uitest.hang.start"
    nonisolated static let stopName = "de.linolaske.eingelaufen.uitest.hang.stop"
    /// „Lauf Nr.:Millisekunden“ des letzten Fensters.
    private(set) var result = "0:-"

    private struct Window { var active = false; var longest = Duration.zero; var number = 0 }
    private nonisolated static let window = OSAllocatedUnfairLock(initialState: Window())

    private init() {
        for name in [Self.startName, Self.stopName] {
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, name, _, _ in
                HangMonitor.received(name.map { $0.rawValue as String } ?? "")
            }, name as CFString, nil, .deliverImmediately)
        }
        let thread = Thread {
            let answered = DispatchSemaphore(value: 0)
            while true {
                let asked = ContinuousClock.now
                DispatchQueue.main.async { answered.signal() }
                answered.wait()
                let waited = ContinuousClock.now - asked
                HangMonitor.window.withLock { if $0.active { $0.longest = max($0.longest, waited) } }
                Thread.sleep(forTimeInterval: 0.005)
            }
        }
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    private nonisolated static func received(_ name: String) {
        let start = name == startName
        // Über den Hauptthread, damit ein Warten, das gerade läuft, noch zum Fenster zählt.
        DispatchQueue.main.async {
            let finished: (Int, Duration) = window.withLock {
                if start { $0 = Window(active: true, longest: .zero, number: $0.number + 1) } else { $0.active = false }
                return ($0.number, $0.longest)
            }
            guard !start else { return }
            MainActor.assumeIsolated {
                let ms = finished.1.components.seconds * 1_000 + finished.1.components.attoseconds / 1_000_000_000_000_000
                shared.result = "\(finished.0):\(ms)"
            }
        }
    }
}

/// Unsichtbar für Finger, lesbar für den Test.
struct HangMonitorLabel: View {
    var body: some View {
        Text(HangMonitor.shared.result).font(.caption2).foregroundStyle(.secondary)
            .accessibilityIdentifier("hangResult").allowsHitTesting(false)
    }
}
#endif
