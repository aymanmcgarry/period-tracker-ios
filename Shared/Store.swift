import Foundation

struct Settings: Codable, Equatable {
    var finishedSetup = false
    var locked = false
    var reminderOn = false
    var reminderOffered = false
    var reminderDaysBefore = 2
    var reminderHour = 9
    var reminderMinute = 0
    var healthOn = false
    var copyOffered = false
    var olderOffered = false
}

/// Everything the app keeps, in one small file.
struct Saved: Codable, Equatable {
    var journal = Journal()
    var settings = Settings()
    var paid = false
}

/// The file lives where the widgets can read it. iPhone encrypts it, and it stays out of iCloud and computer backups.
enum Store {
    static let group = "group.app.cyclamen.ios"

    private static var folder: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) ?? .applicationSupportDirectory
    }
    private static var file: URL { folder.appendingPathComponent("saved.json") }

    enum LoadError: Error { case unreadable }

    /// Throws when a file is there but can't be read, so it never gets replaced by an empty one.
    static func load() throws -> Saved {
        guard FileManager.default.fileExists(atPath: file.path) else { return Saved() }
        do { return try JSONDecoder().decode(Saved.self, from: Data(contentsOf: file)) } catch { throw LoadError.unreadable }
    }

    static func save(_ saved: Saved) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // Widgets draw while the phone is locked, so the file opens after the first unlock since a restart.
        try JSONEncoder().encode(saved).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        // Each write makes a new file, so the mark has to be set again.
        var url = file, values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    static var isLeftOutOfBackup: Bool {
        (try? file.resourceValues(forKeys: [.isExcludedFromBackupKey]))?.isExcludedFromBackup ?? false
    }
}
