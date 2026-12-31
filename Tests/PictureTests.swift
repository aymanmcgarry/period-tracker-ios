import XCTest
@testable import Cyclamen

/// Compares every page with the picture and the words kept in `pictures/`. A page that changed on purpose gets new ones: run the plan "record", look at them, then scripts/keep_pictures.py.
@MainActor
final class PictureTests: XCTestCase {
    static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("pictures")
    /// Fewer spots than this are the edges of letters.
    static let allowed = 6

    override func setUp() async throws { executionTimeAllowance = 1500 }

    func testEveryPageLooksAndSaysWhatItShould() async throws {
        // Another iPhone or iOS draws letters a little differently, so the kept pictures only fit this one.
        let isTheirs = UIScreen.main.bounds.width == 402 && UIDevice.current.systemVersion.hasPrefix("26.2")
        try XCTSkipUnless(isTheirs, "The pictures are from an iPhone 17 with iOS 26.2")
        let usual = Reminder.hand
        defer { Reminder.hand = usual }
        let records = ProcessInfo.processInfo.environment["RECORD"] == "1"
        let words = Self.folder.appendingPathComponent("words.json")
        var kept = (try? JSONDecoder().decode([String: [String]].self, from: Data(contentsOf: words))) ?? [:]
        if records { try? FileManager.default.removeItem(at: Self.folder); try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true); kept = [:] }
        var seen: Set<String> = []
        for walk in Walks.all {
            let began = Date.now
            let (steps, problem) = await walk.go()
            if let problem { XCTFail("\(walk.name): \(problem)") }
            for (index, step) in steps.enumerated() {
                let name = "\(walk.name)-\(index + 1)"
                XCTAssertTrue(seen.insert(name).inserted, "two walks are called \(walk.name)")
                if records {
                    kept[name] = [step.name] + step.lines
                    try step.picture.pngData()?.write(to: Self.folder.appendingPathComponent(name + ".png"))
                    continue
                }
                let before = Set(kept[name] ?? []), now = Set([step.name] + step.lines)
                XCTAssertTrue(before == now, "\(name) (\(step.name)) says something else. Gone: \(before.subtracting(now).sorted()). New: \(now.subtracting(before).sorted())")
                let spots = UIImage(contentsOfFile: Self.folder.appendingPathComponent(name + ".webp").path).map { Pixels($0).differences(from: Pixels(step.picture)) } ?? .max
                if spots > Self.allowed {
                    XCTFail("\(name) (\(step.name)) looks different in \(spots) spots")
                    let shot = XCTAttachment(image: step.picture)
                    shot.name = "changed-\(name)"; shot.lifetime = .keepAlways
                    add(shot)
                }
            }
            print("walk \(walk.name): \(steps.count) steps in \(Date.now.timeIntervalSince(began).formatted(.number.precision(.fractionLength(1)))) s")
        }
        if records {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            try encoder.encode(kept).write(to: words)
        } else {
            XCTAssertEqual(seen, Set(kept.keys), "a step is missing or new")
        }
    }
}
