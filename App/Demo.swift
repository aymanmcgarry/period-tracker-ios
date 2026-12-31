#if DEBUG
import Foundation

/// Starting points for tests and pictures. Not part of the App Store version.
@MainActor
enum Demo {
    /// Tests that run inside the app put their own here.
    static var arguments = ProcessInfo.processInfo.arguments
    private static func value(_ name: String) -> String? {
        arguments.firstIndex(of: name).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
    }

    /// `-today 2026-12-24` pretends it is that day.
    static var today: Day? { value("-today").flatMap(Day.init(text:)) }
    /// `-store DEU` pretends the App Store is the German one.
    static var store: String? { value("-store") }
    /// Had the plan until yesterday.
    private static var hasEndedPlan: Bool { arguments.contains("-plan-ended") }
    /// Like a new iPhone that Apple has not told about a purchase yet, so only Restore can find it.
    static var hearsNoNews: Bool { arguments.contains("-no-news") }
    /// Apple's page for the subscription never comes, as sometimes happens on iOS 27.
    static var losesPlanPage: Bool { arguments.contains("-no-plan-page") }
    /// `-price $4.99` shows the price page without asking the App Store.
    static var price: String? { value("-price") }
    static var unlocksByItself: Bool { arguments.contains("-unlock") }
    /// Otherwise Apple's passcode page covers the app's own locked screen.
    static var staysLocked: Bool { arguments.contains("-stay-locked") }
    static var tintsWidgets: Bool { arguments.contains("-tinted") }
    static var showsWidgets: Bool { arguments.contains("-widgets") }

    static func prepare() {
        if arguments.contains("-fresh") { try? Store.save(Saved()) }
        guard let name = value("-demo") else { return }
        var saved = Saved()
        saved.settings.finishedSetup = true
        saved.settings.reminderOffered = !arguments.contains("-offer")
        saved.settings.reminderOn = arguments.contains("-reminder")
        saved.settings.healthOn = arguments.contains("-health")
        saved.settings.locked = arguments.contains("-lock")
        // `-until 2040-01-26` keeps the words about the plan the same on every day a test runs.
        let until = value("-until").flatMap(Day.init(text:))?.date() ?? .now + 30 * 86_400
        if arguments.contains("-paid") { saved.plan = Plan(until: until) }
        // Cancelled, and still on until its last day.
        if arguments.contains("-cancelled") { saved.plan = Plan(until: until, renews: false) }
        if hasEndedPlan { saved.plan = Plan(until: .now - 86_400, renews: false) }
        saved.settings.petals = value("-petals").flatMap(PetalColor.init(rawValue:))
        saved.journal.usualLength = 28
        let starts = [Day(2026, 7, 24), Day(2026, 8, 20), Day(2026, 9, 18), Day(2026, 10, 17), Day(2026, 11, 14), Day(2026, 12, 12)]
        for start in name == "one" ? starts.suffix(1) : starts[...] {
            try? saved.journal.save(Period(start: start, end: start + 4), today: Day(2026, 12, 24))
        }
        if name == "many" {
            // Forty years of periods, far more than anyone will log.
            for count in 1...520 { let start = starts[0] - 28 * count; try? saved.journal.save(Period(start: start, end: start + 4), today: starts[0]) }
        }
        if arguments.contains("-notes") {
            for (back, flow, symptoms) in [(12, DayNote.Flow.medium, Set([DayNote.Symptom.cramps, .tired])), (11, .heavy, [.cramps]), (10, .medium, []), (9, .light, []), (2, nil, [.headache])] {
                saved.journal.save(DayNote(day: Day(2026, 12, 24) - back, flow: flow, symptoms: symptoms))
            }
        }
        if name == "gap" { saved.journal.delete(saved.journal.periods[2]) }
        if name == "open" { try? saved.journal.save(Period(start: Day(2027, 1, 9)), today: Day(2027, 1, 9)) }
        try? Store.save(saved)
    }
}
#endif
