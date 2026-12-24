import Foundation

/// Dates and sentences that the app and its widgets share.
enum Words {
    private static func format(_ day: Day, _ template: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = template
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
    static func month(_ month: Month) -> String { format(month.first, "MMMM") }
    static func shortMonth(_ month: Month) -> String { format(month.first, "MMM") }

    /// Dec 22 to 27, or Dec 28 to Jan 2
    static func range(_ days: ClosedRange<Day>) -> String {
        if days.lowerBound == days.upperBound { return short(days.lowerBound) }
        let sameMonth = Month(days.lowerBound) == Month(days.upperBound)
        return "\(short(days.lowerBound)) to \(sameMonth ? String(days.upperBound.parts.day) : short(days.upperBound))"
    }

    static func days(_ count: Int) -> String { count == 1 ? "1 day" : "\(count) days" }

    static let notBirthControl = "An estimate, not birth control."

    /// "16 days to go", for places other people can see. Never names what is coming.
    static func quiet(_ estimate: Estimate) -> String {
        guard let next = estimate.nextPeriod, estimate.moment != .longAgo else { return "Open to update" }
        let days = next - estimate.today
        return days > 0 ? "\(self.days(days)) to go" : days == 0 ? "Today" : "\(self.days(-days)) over"
    }

    static func problem(_ problem: Journal.Problem) -> String {
        switch problem {
        case .inTheFuture: "That day hasn’t happened yet."
        case .endBeforeStart: "The last day is before the first day."
        case .tooLong: "That is over \(Journal.longestPeriod) days. Check the dates."
        case .overlaps(let period): "That overlaps the period on \(range(period.start...(period.end ?? period.start)))."
        case .stillGoing(let period): "The period from \(short(period.start)) is still open. Add its last day first."
        }
    }
}

/// What the Today screen says.
struct TodayWords: Equatable {
    enum Action { case start, end, fix }

    var title: String
    var detail: String
    var label = "Next period"
    var value = ""
    var button = "My period started"
    var action = Action.start
    var foot = Words.notBirthControl

    init(_ e: Estimate) {
        let next = e.nextPeriod
        value = next.map { "about \(Words.long($0))" } ?? ""
        let window = e.fertileWindow.map { "Estimated \(Words.range($0))" } ?? ""
        if !e.journal.showsFertileWindow { foot = "An estimate. Cycles shift." }
        switch e.moment {
        case .nothingLogged:
            title = "Add your last period"; detail = "Then you’ll see where you are."; label = ""; foot = ""
        case .period(let day):
            let last = e.journal.last!
            title = "Day \(day) of your period"
            detail = day > 7 ? "Over 7 days is worth telling a doctor." : "Started \(Words.full(last.start))"
            if last.end == nil {
                label = "Usually lasts"; value = Words.days(e.periodDays)
                button = "My period ended"; action = .end
                foot = "Tap when it’s over. You can fix dates later."
            } else {
                button = "Change dates"; action = .fix
            }
        case .endForgotten:
            title = "Did your period end?"; detail = "It started \(Words.full(e.journal.last!.start))"
            button = "Add the last day"; action = .fix
        case .beforeWindow(let days):
            title = days == 1 ? "Fertile window tomorrow" : "Fertile window in \(Words.days(days))"; detail = window
        case .fertile:
            title = "Fertile window"; detail = window
        case .waiting(let days):
            title = days == 1 ? "Period due tomorrow" : "Period in \(Words.days(days))"; detail = "Could be a few days either way"
        case .due:
            title = "Period due today"; detail = "Could be a few days either way"
            label = "Expected"; foot = "Tap when it starts, today or later."
        case .late(let days):
            title = "\(Words.days(days)) late"; detail = "This is common. Cycles shift."
            label = "Expected"; value = Words.long(next!); foot = "If you could be pregnant, a test can tell you."
        case .longAgo:
            title = "Time to catch up"; detail = "Add your latest dates to restart the estimates."
            label = "Last started"; value = Words.long(e.journal.last!.start); foot = "If your periods have stopped, see a doctor."
        }
    }
}
