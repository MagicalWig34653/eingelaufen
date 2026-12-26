import Foundation
import GearCore
import SwiftData
import Testing
@testable import Eingelaufen

/// Data imported from Apple Health must not reach the iPhone/iCloud backup (App Review 5.1.3(ii)). Uses the app's real
/// storage locations: database with side files, photos, Live Activity memory. The app export stays the only way to move.
@Suite(.serialized) struct BackupExclusionTests {
    private let fm = FileManager.default

    /// Excluded if the item or one of its parent directories carries the flag (a directory excludes its contents).
    /// Only up to the app's container: the simulator's folders on the Mac are excluded themselves.
    private func isExcluded(_ file: URL) -> Bool {
        var url = URL(fileURLWithPath: file.path)
        while url.path.count > NSHomeDirectory().count {
            if (try? url.resourceValues(forKeys: [.isExcludedFromBackupKey]))?.isExcludedFromBackup == true { return true }
            url = URL(fileURLWithPath: url.deletingLastPathComponent().path)
        }
        return false
    }

    @Test("Every file the app writes is excluded from the device backup")
    func everyDataFileIsExcluded() async throws {
        // Start from an unprotected directory, as an installation of an earlier build has it.
        var support = URL.applicationSupportDirectory
        try fm.createDirectory(at: support, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = false
        try support.setResourceValues(values)

        let container = try Stores.makeContainer(inMemory: false)
        try await PersistenceActor(modelContainer: container).load(MapperTests.fullDataset(), now: t0)
        let photo = "backup-exclusion/photo.jpg"
        try MediaStore.standard.write(BackupMedia(path: photo, data: Data([0xFF, 0xD8])))
        FileShownStore().setShown([UUID()])

        let store = try #require(container.configurations.first).url
        let written = [store, URL(fileURLWithPath: store.path + "-wal"), URL(fileURLWithPath: store.path + "-shm"),
                       MediaStore.standard.root.appendingPathComponent(photo),
                       URL.applicationSupportDirectory.appendingPathComponent("liveactivity-shown.json")]
        for file in written {
            #expect(fm.fileExists(atPath: file.path), "missing: \(file.lastPathComponent)")
            #expect(isExcluded(file), "in the backup: \(file.lastPathComponent)")
        }
        // Anything else below Application Support (external storage folder, future files) is covered too.
        for path in try fm.subpathsOfDirectory(atPath: URL.applicationSupportDirectory.path) {
            let file = URL.applicationSupportDirectory.appendingPathComponent(path)
            #expect(isExcluded(file), "in the backup: \(path)")
        }
    }
}
