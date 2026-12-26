import Foundation

/// The file lives where the widgets can read it. iPhone encrypts it, and it stays out of iCloud and computer backups.
enum Store {
    static let group = "group.app.cyclamen.ios"

    private static var folder: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) ?? .applicationSupportDirectory
    }
    static var file: URL { folder.appendingPathComponent("saved.json") }
    /// Always holds the same as `file`, and is read only if that one gets damaged.
    static var spare: URL { folder.appendingPathComponent("spare.json") }

    enum LoadError: Error { case unreadable }

    /// Throws when a file is there but can't be read, so it never gets replaced by an empty one.
    static func load() throws -> Saved {
        let there = [file, spare].filter { FileManager.default.fileExists(atPath: $0.path) }
        for url in there {
            if let data = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(Saved.self, from: data) { return saved }
        }
        if there.isEmpty { return Saved() }
        throw LoadError.unreadable
    }

    static func save(_ saved: Saved) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(saved)
        for var url in [file, spare] {
            // Widgets draw while the phone is locked, so the file opens after the first unlock since a restart.
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            // Each write makes a new file, so the mark has to be set again.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try url.setResourceValues(values)
        }
    }

    static var isLeftOutOfBackup: Bool {
        [file, spare].allSatisfy { (try? $0.resourceValues(forKeys: [.isExcludedFromBackupKey]))?.isExcludedFromBackup ?? false }
    }
}
