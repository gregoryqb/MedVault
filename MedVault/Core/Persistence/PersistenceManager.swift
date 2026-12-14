import Foundation
import SwiftData

/// Creates the single on-device store for health data (H-PHI-02).
///
/// H-TS-03 (45 CFR 164.312(a)(2)(iv), eCFR 2026-12-08):
/// - the store directory and every file in it use `FileProtectionType.complete`, so the files are
///   unreadable while the device is locked;
/// - the directory is excluded from iCloud and Finder backups.
/// Contents are additionally encrypted per record by `RecordCipher`.
enum PersistenceManager {
    static let schema = Schema([PersistedRecord.self, PersistedAuditEvent.self])
    static let protection = FileProtectionType.complete

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        if inMemory {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try ModelContainer(for: schema, configurations: configuration)
        }
        let directory = try storeDirectory()
        let configuration = ModelConfiguration(
            schema: schema,
            url: directory.appending(path: "MedVault.store"),
            cloudKitDatabase: .none
        )
        let container = try ModelContainer(for: schema, configurations: configuration)
        try protectContents(of: directory)
        return container
    }

    static func storeDirectory(fileManager: FileManager = .default) throws -> URL {
        let base = try fileManager.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        var directory = base.appending(path: "MedVaultStore", directoryHint: .isDirectory)
        try fileManager.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: protection]
        )
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        return directory
    }

    /// Applies complete protection to the store, -wal, and -shm files SwiftData created.
    static func protectContents(of directory: URL, fileManager: FileManager = .default) throws {
        try fileManager.setAttributes([.protectionKey: protection], ofItemAtPath: directory.path)
        for file in try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) {
            try fileManager.setAttributes([.protectionKey: protection], ofItemAtPath: file.path)
        }
    }
}
