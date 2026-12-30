import Foundation

/// Dates and sentences that the app and its widgets share.
enum Words {
    /// The language the app is showing, which can differ from the iPhone's region.
    static let locale: Locale = {
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        // The country decides which digits and month names Arabic uses.
        if isArabic, Locale.current.language.languageCode == .arabic { return .current }
        return Locale(identifier: language.hasPrefix("en") ? "en_US" : language)
    }()
    /// The app counts in the same months everywhere, also on iPhones set to the Islamic or another calendar.
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        return calendar
    }()
    static let comma = isArabic ? "، " : ", "
    private static let isEnglish = locale.identifier == "en_US"

    /// English keeps the exact pattern. Other languages put the same parts in their own order.
    private static func format(_ day: Day, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        if isEnglish { formatter.dateFormat = pattern } else { formatter.setLocalizedDateFormatFromTemplate(pattern) }
        return formatter.string(from: day.date())
    }

    /// Dec 24
    static func short(_ day: Day) -> String { format(day, "MMM d") }
    /// Sat, Dec 24
    static func medium(_ day: Day) -> String { format(day, "EEE, MMM d") }
    /// December 24
    static func long(_ day: Day) -> String { format(day, "MMMM d") }
    /// Thursday, December 24
    static func full(_ day: Day) -> String { format(day, "EEEE, MMMM d") }
    /// Dec 24, 2026
    static func dated(_ day: Day) -> String { format(day, "MMM d, yyyy") }
    static func weekday(_ day: Day) -> String { format(day, "EEEE") }
    static func month(_ month: Month) -> String { format(month.first, "LLLL") }
    static func shortMonth(_ month: Month) -> String { format(month.first, "LLL") }
    /// December 2026
    static func monthAndYear(_ month: Month) -> String { format(month.first, "MMMM yyyy") }

    /// Spanish and Portuguese write days and months in small letters, except at the start of a line.
    static func atStart(_ text: String) -> String { text.prefix(1).uppercased(with: locale) + text.dropFirst() }

    /// Dec 22 to 27, or Dec 28 to Jan 2
    static func range(_ days: ClosedRange<Day>) -> String {
        if days.lowerBound == days.upperBound { return short(days.lowerBound) }
        guard isEnglish else {
            let formatter = DateIntervalFormatter()
            formatter.locale = locale
            formatter.calendar = calendar
            formatter.dateTemplate = "MMMd"
            return formatter.string(from: days.lowerBound.date(), to: days.upperBound.date())
        }
        let sameMonth = Month(days.lowerBound) == Month(days.upperBound)
        return "\(short(days.lowerBound)) to \(sameMonth ? String(days.upperBound.parts.day) : short(days.upperBound))"
    }

    static func days(_ count: Int) -> String { say(count, one: "1 day", many: "{0} days") }

    static var notBirthControl: String { say("An estimate, not birth control.") }

    /// "16 days to go", for places other people can see. Never names what is coming.
    static func quiet(_ estimate: Estimate) -> String {
        guard let next = estimate.nextPeriod, estimate.moment != .longAgo else { return say("Open to update") }
        let days = next - estimate.today
        return days > 0 ? say(days, one: "1 day to go", many: "{0} days to go") : days == 0 ? say("Today") : say(-days, one: "1 day over", many: "{0} days over")
    }

    static func problem(_ problem: Journal.Problem) -> String {
        switch problem {
        case .inTheFuture: say("That day hasn’t happened yet.")
        case .endBeforeStart: say("The last day is before the first day.")
        case .tooLong: say("That is over {0} days. Check the dates.", Journal.longestPeriod)
        case .overlaps(let period): say("That overlaps the period on {0}.", range(period.start...(period.end ?? period.start)))
        case .stillGoing(let period): say("The period from {0} is still open. Add its last day first.", short(period.start))
        }
    }
}

extension Saved {
    /// What Settings says about the plan, or nothing when there is none or it has ended.
    func planLine(at now: Date) -> String? {
        guard let plan, plan.isOn(at: now) else { return nil }
        if plan.paymentProblem { return say("Apple couldn’t charge your card. Update it in Manage subscription to keep Plus.") }
        let day = Words.long(Day(plan.until))
        return plan.renews ? say("Renews {0}", day) : say("Cancelled. Stays on until {0}.", day)
    }
}

extension DayNote.Flow {
    var name: String {
        switch self {
        case .light: say("Light")
        case .medium: say("Medium")
        case .heavy: say("Heavy")
        }
    }
}

extension DayNote.Symptom {
    var name: String {
        switch self {
        case .cramps: say("Cramps")
        case .headache: say("Headache")
        case .backache: say("Backache")
        case .bloating: say("Bloating")
        case .tired: say("Tired")
        case .lowMood: say("Low mood")
        }
    }
}

/// What the Today screen says.
struct TodayWords: Equatable {
    enum Action { case start, end, fix }

    var title: String
    var detail: String
    var label = say("Next period")
    var value = ""
    var button = say("My period started")
    var action = Action.start
    var foot = Words.notBirthControl

    init(_ e: Estimate) {
        let next = e.nextPeriod
        value = next.map { say("about {0}", Words.long($0)) } ?? ""
        let window = e.fertileWindow.map { say("Estimated {0}", Words.range($0)) } ?? ""
        if !e.journal.showsFertileWindow { foot = say("An estimate. Cycles shift.") }
        switch e.moment {
        case .nothingLogged:
            title = say("Add your last period"); detail = say("Then you’ll see where you are."); label = ""; foot = ""
            button = say("Add my last period")
        case .period(let day):
            let last = e.journal.last!
            title = say("Day {0} of your period", day)
            detail = day > 8 ? say("It may help to talk with a doctor.") : say("Started {0}", Words.full(last.start))
            if last.end == nil {
                label = say("Usually lasts"); value = Words.days(e.periodDays)
                button = say("My period ended"); action = .end
                foot = say("Tap when it’s over. You can fix dates later.")
            } else {
                button = say("Change dates"); action = .fix
            }
        case .endForgotten:
            title = say("Did your period end?"); detail = say("It started {0}", Words.full(e.journal.last!.start))
            button = say("Add the last day"); action = .fix
        case .beforeWindow(let days):
            title = days == 1 ? say("Fertile window tomorrow") : say("Fertile window in {0} days", days); detail = window
        case .fertile:
            title = say("Fertile window"); detail = window
        case .waiting(let days):
            title = days == 1 ? say("Period due tomorrow") : say("Period in {0} days", days); detail = say("Could be a few days either way")
        case .due:
            title = say("Period due today"); detail = say("Could be a few days either way")
            label = say("Expected"); foot = say("Tap when it starts, today or later.")
        case .late(let days):
            title = say(days, one: "1 day late", many: "{0} days late")
            // Calming for the first week. After that it would be false comfort.
            detail = days <= 7 ? say("This is common. Cycles shift.") : say("It may help to talk with a doctor.")
            label = say("Expected"); value = Words.long(next!); foot = say("If you could be pregnant, a test can tell you.")
        case .longAgo:
            title = say("Time to catch up"); detail = say("Add your latest dates to restart the estimates.")
            label = say("Last started"); value = Words.long(e.journal.last!.start); foot = say("If your periods have stopped, see a doctor.")
        }
    }
}

/// What the "Plan around it" screen says about some dates.
struct DatesWords: Equatable {
    let title: String, detail: String
    /// Whether moving the dates could help.
    var offersOthers = false

    init(_ answer: Estimate.Answer) {
        switch answer {
        case .clear:
            title = say("Looks clear"); detail = say("No period is expected then, even if it comes a little early or late.")
        case .close(let days):
            title = say("Close call"); offersOthers = true
            detail = say("Your period is expected {0}. A little early or late, and it touches these dates.", Words.range(days))
        case .expected(let days):
            title = say("Your period is likely then"); detail = say("Expected {0}.", Words.range(days)); offersOthers = true
        case .tooFar:
            title = say("Too far ahead to say"); detail = say("Cycles shift a little every month. Check again closer to the date.")
        case .noDates:
            title = say("Add your last period"); detail = say("Then you’ll see where you are.")
        }
    }
}
