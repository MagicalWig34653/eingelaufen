import Foundation
import GearCore
import Testing
@testable import Eingelaufen

/// Karte 91BB6798 („Hängt manchmal“, Hauptthread rund 1 s blockiert): mit einem Bestand dieser Größe darf die Arbeit
/// des Schreibers den Hauptthread nicht aufhalten. Gemessen wird die längste Zeit, in der der Hauptthread nicht reagiert.
private actor StallRecorder {
    private(set) var longest = Duration.zero
    func record(_ d: Duration) { longest = max(longest, d) }
}

/// Fragt den Hauptthread im 5-ms-Takt an, während `work` läuft; liefert die längste Wartezeit.
private func longestMainStall(during work: @Sendable () async throws -> Void) async throws -> Duration {
    let recorder = StallRecorder()
    let probe = Task.detached(priority: .high) {
        while !Task.isCancelled {
            let asked = ContinuousClock.now
            await MainActor.run {}
            await recorder.record(ContinuousClock.now - asked)
            try? await Task.sleep(for: .milliseconds(5))
        }
    }
    try await Task.sleep(for: .milliseconds(200))
    let started = ContinuousClock.now
    try await work()
    print("MESSUNG Dauer (ms): \(milliseconds(ContinuousClock.now - started))")
    probe.cancel()
    await probe.value
    return await recorder.longest
}

private func milliseconds(_ d: Duration) -> Int {
    Int(d.components.seconds * 1_000 + d.components.attoseconds / 1_000_000_000_000_000)
}

@Suite(.serialized) struct ResponsivenessTests {

    /// Wie in der App: das Modell (und damit der Schreiber) entsteht auf dem Hauptthread.
    @MainActor
    private func largeModel() async throws -> AppModel {
        let model = AppModel(container: try Stores.makeContainer(inMemory: true), healthSource: DebugHealthSource(batches: []),
                             notificationCenter: RecordingNotificationCenter())
        try await model.persistence.load(Fixtures.large)
        _ = try await model.persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .connected)),
                                              now: Fixtures.at(day: 0))
        return model
    }

    /// Die drei Wege, die in der App ohne sichtbaren Anlass oder nach einem Tipp den ganzen Bestand lesen.
    @Test func writerWorkDoesNotBlockTheMainThread() async throws {
        let model = try await largeModel()
        let open = try await model.persistence.dataset().pendings.first { $0.state == .suggested }
        let pending = try #require(open)

        // Vordergrund: Health-Abgleich ohne Neues.
        let sync = try await longestMainStall { await model.syncHealth() }
        // Vordergrund: Mitteilungen abgleichen.
        let notify = try await longestMainStall { await model.refreshNotifications(requestPermission: false) }
        // Tipp im Posteingang.
        let resolve = try await longestMainStall {
            _ = await model.run(.resolvePending(id: pending.id, action: .confirm(proposalRevision: pending.proposalRevision), remember: false))
        }
        print("MESSUNG Hauptthread blockiert (ms): Abgleich \(milliseconds(sync)), Mitteilungen \(milliseconds(notify)), Zuordnen \(milliseconds(resolve))")
        // Die Arbeit selbst dauert hier um 100 bis 200 ms; nichts davon darf auf dem Hauptthread liegen.
        // (Unter 50 ms, damit auch ein Gerät mit Datei-Speicher weit unter der 250-ms-Hängergrenze von iOS bleibt.)
        #expect(sync < .milliseconds(50))
        #expect(notify < .milliseconds(50))
        #expect(resolve < .milliseconds(50))
    }
}
