import ActivityKit
import Foundation
import GearCore
import OSLog

// M7: gleicht den Posteingang mit der Live Activity ab (ARCHITEKTUR A-04: nach dem Commit). Der Kern
// (`LiveActivityPlanner`) entscheidet Start, Update und Ende; hier wird das nur in ActivityKit-Aufrufe übersetzt.
// Tasten laufen über denselben Befehl wie der Posteingang (`resolvePending`, ein Commit, T-10).

enum LiveActivityClientError: Error { case startFailed }

/// Dünne Hülle um ActivityKit, damit App-Tests den Koordinator ohne System prüfen können.
protocol LiveActivityClient: Sendable {
    /// Vom Nutzer erlaubt (`ActivityAuthorizationInfo.areActivitiesEnabled`, F-09).
    func enabled() async -> Bool
    /// Zustand der laufenden Aktivität, `nil` wenn keine läuft (auch nach Ablauf oder Wegwischen).
    func running() async -> LiveActivityContent?
    func start(_ content: LiveActivityContent) async throws
    func update(_ content: LiveActivityContent) async
    /// Alle eigenen Aktivitäten sofort entfernen.
    func end() async
}

/// Einträge, die schon eine Aktivität hatten (Kern: `LiveActivityPlanner.remember`). Reine Anzeige-Buchführung.
protocol LiveActivityMemory: Sendable {
    func shown() -> Set<UUID>
    func setShown(_ ids: Set<UUID>)
}

actor LiveActivityCoordinator {
    let persistence: PersistenceActor
    let client: any LiveActivityClient
    let memory: any LiveActivityMemory
    private var last: Task<LiveActivityStep, Never>?
    private let log = Logger(subsystem: "de.linolaske.eingelaufen", category: "liveactivity")

    init(persistence: PersistenceActor, client: any LiveActivityClient, memory: any LiveActivityMemory) {
        self.persistence = persistence
        self.client = client
        self.memory = memory
    }

    /// `mayStart`: App im Vordergrund oder `LiveActivityIntent` (F-07). `explicit`: der Nutzer verlangt sie ausdrücklich.
    /// Abgleiche laufen nacheinander, sonst sähen zwei „keine läuft“ und starteten doppelt.
    @discardableResult
    func refresh(mayStart: Bool, explicit: Bool = false) async -> LiveActivityStep {
        let previous = last
        let task = Task {
            _ = await previous?.value
            return await self.runOnce(mayStart: mayStart, explicit: explicit)
        }
        last = task
        return await task.value
    }

    private func runOnce(mayStart: Bool, explicit: Bool) async -> LiveActivityStep {
        guard let dataset = try? await persistence.dataset() else { return .none }
        let running = await client.running()
        let desired = LiveActivityPlanner.content(in: dataset)
        let step = LiveActivityPlanner.step(desired: desired, running: running,
                                            enabled: await client.enabled(), mayStart: mayStart, shown: memory.shown(),
                                            explicit: explicit)
        var showing = running
        switch step {
        case .start(let content):
            do {
                try await client.start(content)
                showing = content
                log.info("gestartet")
            } catch {
                // Fallback: Posteingang und Mitteilung reichen (SPEC 7.3); beim nächsten Vordergrund erneut versuchen.
                log.error("Start fehlgeschlagen: \(String(describing: error), privacy: .public)")
                memory.setShown(LiveActivityPlanner.remember(shown: memory.shown(), showing: nil, in: dataset))
                return .none
            }
        case .update(let content):
            await client.update(content)
            showing = content
        case .end:
            await client.end()
            showing = nil
            log.info("beendet")
        case .none:
            // Nach dem Ablauf liegt die beendete Karte noch bis zu 4 h auf dem Sperrbildschirm (F-09): Ist nichts mehr
            // offen, auch sie entfernen, sonst stünden dort Tasten ohne Wirkung.
            if desired == nil { await client.end() }
        }
        memory.setShown(LiveActivityPlanner.remember(shown: memory.shown(), showing: showing, in: dataset))
        return step
    }

    /// Taste der Live Activity. Erledigt, veraltet oder unbekannt → keine Buchung; danach Update oder Ende.
    func handle(_ tap: LiveActivityTap, now: Date) async {
        _ = try? await persistence.apply(.resolvePending(id: tap.pendingID, action: tap.action, remember: false), now: now)
        _ = await OutboxDispatcher(persistence: persistence).deliver(to: NoSideEffects(), now: now)
        await refresh(mayStart: false)
    }
}

/// Echtes ActivityKit.
struct SystemLiveActivityClient: LiveActivityClient {
    private var activities: [Activity<OpenAssignmentsAttributes>] { Activity<OpenAssignmentsAttributes>.activities }

    func enabled() async -> Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    func running() async -> LiveActivityContent? {
        activities.first { $0.activityState == .active || $0.activityState == .stale }?.content.state
    }

    func start(_ content: LiveActivityContent) async throws {
        await end() // keine abgelaufene Karte neben der neuen
        _ = try Activity.request(attributes: OpenAssignmentsAttributes(), content: ActivityContent(state: content, staleDate: nil),
                                 pushType: nil)
    }

    func update(_ content: LiveActivityContent) async {
        for activity in activities { await activity.update(ActivityContent(state: content, staleDate: nil)) }
    }

    func end() async {
        for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
    }
}

/// Ohne Live Activities (Tests ohne `-UITestLiveActivities`, wie „vom Nutzer abgeschaltet“).
struct DisabledLiveActivityClient: LiveActivityClient {
    func enabled() async -> Bool { false }
    func running() async -> LiveActivityContent? { nil }
    func start(_ content: LiveActivityContent) async throws { throw LiveActivityClientError.startFailed }
    func update(_ content: LiveActivityContent) async {}
    func end() async {}
}

/// Merkliste nur im Speicher (Tests).
final class MemoryShownStore: LiveActivityMemory, @unchecked Sendable {
    private let lock = NSLock()
    private var value: Set<UUID> = []
    func shown() -> Set<UUID> { lock.withLock { value } }
    func setShown(_ ids: Set<UUID>) { lock.withLock { value = ids } }
}

/// Merkliste als kleine Datei unter Application Support (kein UserDefaults: Privacy Manifest ohne Required-Reason-API).
final class FileShownStore: LiveActivityMemory, @unchecked Sendable {
    private let url: URL
    private let lock = NSLock()

    init(url: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("liveactivity-shown.json")) {
        self.url = url
    }

    func shown() -> Set<UUID> {
        lock.withLock {
            guard let data = try? Data(contentsOf: url), let ids = try? JSONDecoder().decode([UUID].self, from: data) else { return [] }
            return Set(ids)
        }
    }

    func setShown(_ ids: Set<UUID>) {
        lock.withLock {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(ids.sorted { $0.uuidString < $1.uuidString }).write(to: url, options: .atomic)
        }
    }
}

/// Einstieg der Intents im App-Prozess (nur im App-Target kompiliert, `EINGELAUFEN_APP`).
@MainActor
enum LiveActivityIntentRunner {
    static func resolve(_ tap: LiveActivityTap) async { await AppEnvironment.model.handleLiveActivity(tap) }
    static func show() async { await AppEnvironment.model.showLiveActivity() }
}
