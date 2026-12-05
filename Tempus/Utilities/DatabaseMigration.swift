//
//  DatabaseMigration.swift
//  Tempus
//
//  One-time migration of the database from Application Support to the App Group container
//

import Foundation

enum DatabaseMigration {

    /// Copies the database from its old Application Support location into the App Group
    /// container, if it exists there and hasn't been migrated yet.
    static func migrateToAppGroupIfNeeded() {
        let fileManager = FileManager.default

        guard let oldDirectory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
              let newDirectory = AppGroup.containerURL else {
            return
        }

        let name = AppGroup.databaseName
        let oldDatabaseURL = oldDirectory.appendingPathComponent(name)
        let newDatabaseURL = newDirectory.appendingPathComponent(name)

        guard fileManager.fileExists(atPath: oldDatabaseURL.path),
              !fileManager.fileExists(atPath: newDatabaseURL.path) else {
            return
        }

        do {
            try fileManager.createDirectory(at: newDirectory, withIntermediateDirectories: true)
            try fileManager.copyItem(at: oldDatabaseURL, to: newDatabaseURL)

            // Copy SQLite sidecar files if present
            for suffix in ["-shm", "-wal"] {
                let oldURL = oldDirectory.appendingPathComponent(name + suffix)
                if fileManager.fileExists(atPath: oldURL.path) {
                    try? fileManager.copyItem(at: oldURL, to: newDirectory.appendingPathComponent(name + suffix))
                }
            }
        } catch {
            #if DEBUG || DEVELOPMENT
            print("DEBUG: Database migration to App Group failed: \(error)")
            #endif
        }
    }
}
