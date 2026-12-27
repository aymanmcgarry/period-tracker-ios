import XCTest
@testable import Cyclamen

/// Only in the copy that `scripts/break_app.py` makes: walks through the app once for every broken line that a walk comes past.
@MainActor
final class BreakTests: XCTestCase {
    private let folder = URL(fileURLWithPath: ProcessInfo.processInfo.environment["BREAK_OUT"] ?? "/tmp")
    override func setUp() async throws { executionTimeAllowance = 7000 }

    /// The same walk twice, because a page that never looks the same can't tell anything.
    func testFirstWithoutABreak() async throws {
        var seen: [String: [Int]] = [:], lines: [String: [[String]]] = [:], times: [String: Double] = [:], stuck: [String] = []
        for walk in Walks.all {
            _ = Breaks.takeSeen()
            let began = Date.now
            let first = await walk.go()
            times[walk.name] = Date.now.timeIntervalSince(began)
            seen[walk.name] = Breaks.takeSeen().sorted()
            let second = await walk.go()
            lines[walk.name] = first.steps.map(\.lines)
            if let problem = first.problem { print("walk \(walk.name) has a problem: \(problem)"); stuck.append(walk.name) }
            if first.steps.map(\.lines) != second.steps.map(\.lines) { print("walk \(walk.name) says something else the second time") }
            for (index, step) in first.steps.enumerated() {
                try step.picture.pngData()?.write(to: folder.appendingPathComponent("\(walk.name)-\(index + 1).png"))
                if index < second.steps.count {
                    let spots = Pixels(step.picture).differences(from: Pixels(second.steps[index].picture))
                    if spots > 0 { print("walk \(walk.name) \(step.name) differs in \(spots) spots the second time") }
                }
            }
        }
        try JSONEncoder().encode(seen).write(to: folder.appendingPathComponent("seen.json"))
        try JSONEncoder().encode(lines).write(to: folder.appendingPathComponent("lines.json"))
        try JSONEncoder().encode(stuck).write(to: folder.appendingPathComponent("stuck.json"))
        try JSONEncoder().encode(times).write(to: folder.appendingPathComponent("times.json"))
    }

    /// `todo.json` lists the breaks. Each result is written down at once, so the script can go on after a crash.
    func testEachBreak() async throws {
        func read<T: Decodable>(_ name: String, _ kind: T.Type) throws -> T { try JSONDecoder().decode(kind, from: Data(contentsOf: folder.appendingPathComponent(name))) }
        let seen = try read("seen.json", [String: [Int]].self), lines = try read("lines.json", [String: [[String]]].self), times = try read("times.json", [String: Double].self)
        // A walk that doesn't reach its end without a break either says nothing by stopping there.
        let stuck = try read("stuck.json", [String].self)
        let log = try FileHandle(forWritingTo: folder.appendingPathComponent("results.txt"))
        try log.seekToEnd()
        func write(_ line: String) { try? log.write(contentsOf: Data((line + "\n").utf8)) }
        for number in try read("todo.json", [Int].self) {
            write("start \(number)")
            let walks = Walks.all.filter { seen[$0.name]!.contains(number) }.sorted { times[$0.name]! < times[$1.name]! }
            var noticed: String?
            for walk in walks where noticed == nil {
                let usual = lines[walk.name]!
                var index = 0
                Breaks.active = number
                let (_, problem) = await walk.go { step in
                    defer { index += 1 }
                    guard index < usual.count else { noticed = "\(walk.name): one step more"; return false }
                    if step.lines != usual[index] { noticed = "\(walk.name)-\(index + 1) words"; return false }
                    let picture = UIImage(contentsOfFile: self.folder.appendingPathComponent("\(walk.name)-\(index + 1).png").path)!
                    let spots = Pixels(picture).differences(from: Pixels(step.picture))
                    if spots > PictureTests.allowed { noticed = "\(walk.name)-\(index + 1) picture \(spots)"; return false }
                    return true
                }
                Breaks.active = -1
                if noticed == nil, let problem, !stuck.contains(walk.name) { noticed = "\(walk.name): \(String(describing: problem).prefix(60))" }
            }
            write("done \(number) \(noticed.map { "noticed \($0)" } ?? "slipped \(walks.count)")")
        }
        write("finished")
    }
}
