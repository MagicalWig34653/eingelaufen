import Foundation
import GearCore
import Observation
import SwiftData
import UIKit

/// Verbindet die Oberfläche mit dem einzigen Schreiber (`PersistenceActor`). Die UI liest über `@Query`
/// und schreibt nur über Befehle (ARCHITEKTUR 3.2).
@MainActor @Observable
final class AppModel {
    let persistence: PersistenceActor
    /// Verständliche Meldung zum letzten fehlgeschlagenen Befehl (wird im Alert gezeigt).
    var errorMessage: String?
    /// Meldung zum Verbinden mit Apple Health. Eigenes Feld, weil die auslösende Ansicht (auch im Blatt) sie zeigt:
    /// ein Hinweis an der Wurzel würde das Einstellungen-Blatt schließen.
    var healthError: String?
    /// Meldung zu einer gewählten Backup-Datei. Aus demselben Grund eigenes Feld: das Einstellungen-Blatt bleibt offen.
    var importError: String?

    /// Ziel nach einer Benachrichtigung („Andere auswählen“, „Prüfen“, Tippen auf die Meldung); `MainTabs` navigiert.
    var notificationRoute: NotificationRoute?
    let notifications: NotificationCoordinator
    /// M7: Live Activity „Offene Zuordnungen“ (SPEC 7.3).
    let liveActivities: LiveActivityCoordinator
    /// M8: Datensicherung und Löschen; Fotos unter Application Support/Media.
    let backup: BackupService

    private let health: HealthImporter

    init(container: ModelContainer, healthSource: any HealthWorkoutSource = HealthKitWorkoutSource(),
         notificationCenter: any NotificationCenterClient = SystemNotificationCenter(),
         liveActivityClient: any LiveActivityClient = DisabledLiveActivityClient(),
         liveActivityMemory: any LiveActivityMemory = MemoryShownStore()) {
        let persistence = PersistenceActor(modelContainer: container)
        let notifications = NotificationCoordinator(persistence: persistence, center: notificationCenter)
        let liveActivities = LiveActivityCoordinator(persistence: persistence, client: liveActivityClient, memory: liveActivityMemory)
        self.persistence = persistence
        self.notifications = notifications
        self.liveActivities = liveActivities
        backup = BackupService(persistence: persistence, media: .standard)
        // Auch Importe aus dem Hintergrundweckruf planen Benachrichtigungen, aber fragen nie nach der Erlaubnis.
        health = HealthImporter(source: healthSource, store: NotifyingImportStore(base: persistence, notifications: notifications,
                                                                      liveActivities: liveActivities),
                                now: { Date() })
    }

    // MARK: Benachrichtigungen (SPEC 7.2, 7.4)

    /// Abgleich mit der Mitteilungszentrale. `requestPermission` nur aus der Oberfläche (kontextbezogen, Kern entscheidet).
    func refreshNotifications(requestPermission: Bool) async {
        await notifications.refresh(now: Date(), requestPermission: requestPermission)
    }

    func notificationAuthorization() async -> NotificationAuthorization { await notifications.center.authorization() }

    /// Antwort aus der Mitteilungszentrale (auch im Hintergrund): derselbe Befehl wie im Posteingang.
    func handleNotification(actionIdentifier: String, categoryIdentifier: String, userInfo: [String: String]) async {
        switch await notifications.handle(actionIdentifier: actionIdentifier, categoryIdentifier: categoryIdentifier,
                                          userInfo: userInfo, now: Date()) {
        case .openInbox: notificationRoute = .inbox
        case .openMaintenance(let gearID): notificationRoute = .gear(gearID)
        case .resolve, .none: break
        }
        // Eine Aktion im Hintergrund ändert den Posteingang: Live Activity nachziehen (Update/Ende, kein Start, F-07).
        await refreshLiveActivity()
    }

    // MARK: Live Activity (SPEC 7.3, PLATTFORM F-07…F-09)

    /// Start nur im Vordergrund oder auf ausdrücklichen Wunsch per `LiveActivityIntent`; Update/Ende immer.
    func refreshLiveActivity(explicit: Bool = false) async {
        let foreground = UIApplication.shared.applicationState == .active
        await liveActivities.refresh(mayStart: foreground || explicit, explicit: explicit)
    }

    /// Taste der Live Activity (`ResolveAssignmentIntent`, im App-Prozess): derselbe Befehl wie im Posteingang.
    func handleLiveActivity(_ tap: LiveActivityTap) async {
        await liveActivities.handle(tap, now: Date())
        await refreshNotifications(requestPermission: false)
    }

    /// Kurzbefehl/Steuerelement (`ShowOpenAssignmentsIntent`).
    func showLiveActivity() async { await refreshLiveActivity(explicit: true) }

    // MARK: Apple Health (SPEC 6.1)

    func healthChoice() async -> HealthChoice { (try? await persistence.settings().healthChoice) ?? .undecided }

    /// Systemdialog für die Leserechte. Ein Erfolg sagt nichts darüber, was der Nutzer erlaubt hat (F-04).
    func requestHealthAccess() async -> Bool {
        do {
            try await health.requestAuthorization()
            return true
        } catch {
            healthError = error as? HealthSourceError == .unavailable
                ? "Apple Health ist auf diesem Gerät nicht verfügbar."
                : "Apple Health konnte nicht geöffnet werden. Bitte versuche es noch einmal."
            return false
        }
    }

    /// Verbinden bzw. Zeitraum ändern und sofort abgleichen.
    @discardableResult
    func connectHealth(_ window: ImportWindow) async -> Bool {
        guard await requestHealthAccess(), await run(.connectHealth(window)) != nil else { return false }
        await startHealth()
        return true
    }

    /// App-Start und Vordergrund: Beobachter registrieren und abgleichen (ohne Verbindung passiert nichts).
    func startHealth() async { await health.start() }
    func syncHealth() async { await health.sync() }
    /// Nach dem Entsperren: ausstehenden Import nachholen (F-03).
    func retryHealthIfPending() async { await health.retryIfPending() }

    @discardableResult
    func run(_ command: GearCommand) async -> CommandOutcome? {
        do {
            #if DEBUG
            // Shows the failure path in UI tests and review pictures.
            if AppEnvironment.arguments.contains("-UITestFailSave") {
                throw PersistenceError.maintenanceNotFound(UUID())
            }
            #endif
            let outcome = try await persistence.apply(command, now: Date())
            // Seiteneffekte erst nach dem Commit (A-04). Benachrichtigungen (M6) und Live Activity (M7) gleichen danach
            // den ganzen Stand ab.
            _ = await OutboxDispatcher(persistence: persistence).deliver(to: NoSideEffects(), now: Date())
            // Nicht abwarten: Der Systemdialog zur Erlaubnis darf das Speichern nicht aufhalten.
            Task { await refreshNotifications(requestPermission: true) }
            Task { await refreshLiveActivity() }
            return outcome
        } catch {
            errorMessage = Self.message(for: error)
            return nil
        }
    }

    // MARK: Datensicherung und Löschen (SPEC 11, M8)

    /// Nach einem Commit außerhalb von `run`: Outbox zustellen, Mitteilungen abgleichen (ohne Erlaubnisfrage).
    private func afterCommit() async {
        _ = await OutboxDispatcher(persistence: persistence).deliver(to: NoSideEffects(), now: Date())
        Task { await refreshNotifications(requestPermission: false) }
        Task { await refreshLiveActivity() }
    }

    private func attempt(_ work: () async throws -> Void) async -> Bool {
        do {
            try await work()
            await afterCommit()
            return true
        } catch {
            errorMessage = Self.message(for: error)
            return false
        }
    }

    func deleteGear(_ id: UUID) async -> Bool { await attempt { try await backup.deleteGear(id, now: Date()) } }
    func deleteAllData() async -> Bool { await attempt { try await backup.deleteAllData(now: Date()) } }
    func restore(_ candidate: ImportCandidate, mode: RestoreMode) async -> Bool {
        let done = await attempt { try await backup.restore(candidate.document, mode: mode, now: Date()) }
        // Trainings nachholen, die dem Backup fehlen (Anker wurde verworfen); das Blatt wartet nicht darauf.
        if done { Task { await syncHealth() } }
        return done
    }

    func exportBackup(includePhotos: Bool) async -> Data? {
        do { return try await backup.export(includePhotos: includePhotos, now: Date()) } catch {
            errorMessage = Self.message(for: error)
            return nil
        }
    }

    /// Liest eine gewählte Datei (Sicherheitsbereich der Dateien-App) und prüft sie gegen den Bestand.
    func previewBackup(at url: URL) async -> ImportCandidate? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do { return try await backup.preview(try Data(contentsOf: url)) } catch {
            importError = Self.message(for: error)
            return nil
        }
    }

    static func message(for reason: BackupError) -> String {
        switch reason {
        case .malformed: "Diese Datei ist kein Eingelaufen-Backup oder sie ist beschädigt."
        case .unsupportedFormatVersion, .unsupportedSchemaVersion: "Dieses Backup stammt aus einer neueren Version von Eingelaufen. Bitte aktualisiere die App."
        case .invalid: "Das Backup enthält widersprüchliche Daten und wurde nicht übernommen. Dein Bestand ist unverändert."
        }
    }

    static func message(for reason: ComponentPlanError) -> String {
        switch reason {
        case .sameGear: "Ein Teil kann nicht in sich selbst verbaut werden."
        case .sameParent: "Das Teil sitzt schon dort."
        case .gearNotFound: "Diese Ausrüstung gibt es nicht mehr."
        case .gearAlreadyExists: "Dieses Teil existiert bereits."
        case .emptyName: "Bitte gib einen Namen ein."
        case .alreadyMounted: "Das Teil ist schon verbaut. Nutze „Umbauen“."
        case .notMounted: "Das Teil ist gerade nirgends verbaut."
        case .wouldCreateCycle: "So würde sich das Teil selbst enthalten."
        case .overlapsExistingInstallation: "Zu diesem Zeitpunkt war das Teil schon woanders verbaut."
        case .beforeInstallationStart: "Das Datum muss nach dem Einbau liegen."
        }
    }

    static func message(for reason: MaintenanceEntryError) -> String {
        switch reason {
        case .performedInFuture: "Das Datum darf nicht in der Zukunft liegen."
        case .negativeCost: "Die Kosten dürfen nicht negativ sein."
        case .invalidMeasurement: "Bitte gib einen gültigen Messwert ein."
        case .measurementRequired: "Bitte gib den gemessenen Wert ein."
        case .noteRequired: "Bitte beschreibe die Wartung kurz."
        }
    }

    static func message(for reason: PresetError) -> String {
        switch reason {
        case .emptyName: "Bitte gib dem Set einen Namen."
        case .noMembers: "Wähle mindestens ein Ausrüstungsteil."
        case .noSportTypes: "Wähle mindestens eine Sportart."
        case .unknownGear: "Diese Ausrüstung gibt es nicht mehr."
        case .presetNotFound: "Dieses Set gibt es nicht mehr."
        case .presetDoesNotCover: "Das Set gehört nicht zu dieser Sportart."
        }
    }

    static func message(for error: Error) -> String {
        if let backup = error as? BackupError { return message(for: backup) }
        return switch error as? PersistenceError {
        case .emptyName: "Bitte gib einen Namen ein."
        case .gearNotFound: "Diese Ausrüstung gibt es nicht mehr."
        case .gearAlreadyExists, .activityAlreadyExists: "Dieser Eintrag existiert bereits."
        case .invalidDuration: "Die Dauer muss größer als 0 sein."
        case .invalidDistance: "Die Distanz darf nicht negativ sein."
        case .invalidAmount: "Der Betrag darf nicht negativ sein."
        case .startsInFuture: "Der Beginn darf nicht in der Zukunft liegen."
        case .component(let reason): Self.message(for: reason)
        case .maintenance(let reason): Self.message(for: reason)
        case .invalidRule: "Das Intervall muss größer als 0 sein, die Vorwarnung darf es nicht überschreiten."
        case .ruleNotFound: "Diese Regel gibt es nicht mehr."
        case .maintenanceNotFound: "Diesen Eintrag gibt es nicht mehr."
        case .partChangeNotEditable: "Einträge zum Teilewechsel lassen sich nicht einzeln ändern."
        case .pendingNotFound: "Diese Zuordnung gibt es nicht mehr."
        case .activityNotFound: "Diese Aktivität gibt es nicht mehr."
        case .preset(let reason): Self.message(for: reason)
        case nil: "Das hat nicht geklappt. Bitte versuche es noch einmal."
        }
    }
}

enum NotificationRoute: Hashable { case inbox, gear(UUID) }

/// Import-Speicher, der nach jedem Import-Commit Benachrichtigungen und Live Activity abgleicht (Seiteneffekt nach
/// Commit, A-04). Aus dem HealthKit-Weckruf startet keine Live Activity (F-07), eine laufende wird aktualisiert.
struct NotifyingImportStore: ImportStore {
    let base: PersistenceActor
    let notifications: NotificationCoordinator
    let liveActivities: LiveActivityCoordinator

    func importState() async throws -> ImportState { try await base.importState() }
    func commitImport(_ changes: WorkoutChanges, since: Date?, now: Date) async throws -> ImportSummary {
        let summary = try await base.commitImport(changes, since: since, now: now)
        await notifications.refresh(now: now, requestPermission: false)
        let foreground = await MainActor.run { UIApplication.shared.applicationState == .active }
        await liveActivities.refresh(mayStart: foreground)
        return summary
    }
    func recordImportFailure(_ failure: ImportFailure, now: Date) async throws { try await base.recordImportFailure(failure, now: now) }
}

/// Outbox-Handler: Benachrichtigungen und Live Activity gleichen nach der Zustellung den ganzen Stand ab
/// (`NotificationCoordinator.refresh`, `LiveActivityCoordinator.refresh`).
struct NoSideEffects: OutboxHandler {
    func handle(_ item: OutboxItem) async throws {}
}
