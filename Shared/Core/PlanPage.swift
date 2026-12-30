import Foundation

/// What "Manage subscription" does. On iOS 27 Apple's sheet sometimes never comes, and nothing says so.
struct PlanPage: Equatable {
    enum Answer { case sheet, browser, nothing }

    private var asked: Date?

    /// The first press asks for Apple's sheet. A press more than 3 seconds later means that it never came. A quick double tap does nothing more.
    mutating func press(at now: Date) -> Answer {
        guard let asked, now >= asked else { self.asked = now; return .sheet }
        guard now.timeIntervalSince(asked) > 3 else { return .nothing }
        self.asked = nil
        return .browser
    }

    /// The sheet was closed, so the next press asks for it again. Gone within a second means that nobody saw it.
    mutating func closed(at now: Date) {
        if let asked, now.timeIntervalSince(asked) >= 1 { self.asked = nil }
    }
}
