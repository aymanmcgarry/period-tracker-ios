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
    var petals: PetalColor?
    /// The first day of the newest cycle report they have opened.
    var reportSeen: Day?
    /// The day they first saw their cycle on Today.
    var firstVisit: Day?
    /// The paid screen has been open, whoever opened it.
    var planShown: Bool?
    /// The last day Apple’s rating question was asked for.
    var ratingAsked: Day?
}

/// The answers given so far, so closing the app halfway through setup loses nothing.
struct SetupAnswers: Codable, Equatable {
    enum Step: String, Codable { case open, dates, length, fertile }
    var step = Step.open
    var start: Day?
    var end: Day?
    var stillGoing = false
    var length = Estimate.defaultLength
    var knowsLength = true
    var showsFertile = true
}

/// Everything the app keeps, in one small file.
/// Anything added after version 1.0 must be optional, or files from older versions stop opening.
struct Saved: Codable, Equatable {
    var journal = Journal()
    var settings = Settings()
    var plan: Plan?
    var setup: SetupAnswers?
    /// Set from the country of their App Store. Nothing until the App Store has answered once.
    var withoutFertileWindow: Bool?

    /// The journal every estimate starts from.
    var shownJournal: Journal {
        var shown = journal
        if withoutFertileWindow == true { shown.showsFertileWindow = false }
        return shown
    }
    func isPaid(at now: Date) -> Bool { plan?.isOn(at: now) ?? false }
    func petals(at now: Date) -> PetalColor { .shown(chosen: settings.petals, paid: isPaid(at: now)) }
}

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
