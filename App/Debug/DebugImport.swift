#if DEBUG
import Foundation
import GearCore

/// UI-Test (`-UITestImport broken,invalid,hints,valid`): „Backup importieren“ liest der Reihe nach diese erzeugten
/// Dateien, statt den Dateidialog zu öffnen. Der echte Dialog ist in `DataUITests` geprüft; fehlerhafte Dateien kann
/// ein Test dort nicht ablegen. Vorschau und Prüfung laufen unverändert.
@MainActor
enum DebugImport {
    private static var queue: [String] = AppEnvironment.arguments.contains("-EingelaufenInMemory")
        ? AppEnvironment.value(of: "-UITestImport")?.split(separator: ",").map(String.init) ?? []
        : []

    static func next() -> URL? {
        guard !queue.isEmpty else { return nil }
        let kind = queue.removeFirst()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("uitest-\(kind).json")
        guard (try? data(kind).write(to: url)) != nil else { return nil }
        return url
    }

    private static func data(_ kind: String) throws -> Data {
        guard kind != "broken" else { return Data("kein Backup".utf8) }
        var d = Fixtures.basic
        if kind == "invalid" {
            // Zuordnung auf eine Aktivität, die es nicht gibt.
            d.assignments.append(ActivityGearAssignment(activityID: UUID(), gearID: d.gear[0].id, origin: .manual,
                                                        createdAt: Fixtures.at(day: 2)))
        }
        if kind == "hints" { d.gear[0].photoPath = "gear/uitest.jpg" }   // Foto fehlt im Backup: nur ein Hinweis
        return try BackupCodec.encode(BackupDocument(exportedAt: Fixtures.at(day: 20), data: d))
    }
}
#endif
