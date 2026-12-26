import Foundation

/// The numbers and sentences on Patterns.
struct PatternsWords {
    struct Bar: Equatable { let start: Day, length: Int, periodDays: Int }

    /// "27–29", or one number when every cycle was the same.
    let range: String
    let periodDays: Int
    /// The last five cycles, oldest first.
    let bars: [Bar]
    let longest: Int
    let advice: String

    /// Nothing until one cycle is finished.
    init?(_ estimate: Estimate) {
        guard let shortest = estimate.shortest, let longest = estimate.longest else { return nil }
        range = shortest == longest ? digits(shortest) : "\(digits(shortest))–\(digits(longest))"
        periodDays = estimate.periodDays
        self.longest = longest
        bars = estimate.used.suffix(5).map { Bar(start: $0.start, length: $0.length, periodDays: $0.periodDays ?? estimate.periodDays) }
        advice = if shortest < 24 || longest > 38 || estimate.periodDays > 8 {
            say("It may help to talk with a doctor.")
        } else if estimate.used.count < 3 {
            say("A few more cycles will make this clearer.")
        } else if estimate.extraDays == 0 {
            say("Your cycles are close in length, so your estimates are steadier.")
        } else {
            say("Your cycles vary in length, so your estimates are rougher.")
        }
    }
}

/// The next twelve months, starting with the next one.
struct YearAhead {
    struct Item { let month: Month, starts: [Day] }

    let title: String
    let items: [Item]
    let periods: [ClosedRange<Day>]
    let foot: String

    init(_ estimate: Estimate) {
        let months = (1...12).map { Month(estimate.today).advanced(by: $0) }
        let first = months[0], last = months[11]
        let expected = estimate.ahead(through: last.last).map(\.period)
        periods = expected
        title = first.year == last.year ? digits(first.year) : say("{0} to {1}", first.year, last.year)
        items = months.map { month in Item(month: month, starts: expected.map(\.lowerBound).filter { Month($0) == month }) }
        foot = estimate.usesOwnDates ? say("These are estimates from your own cycles. Real dates move, often by several days.")
            : say("These are estimates from a {0} day cycle. Real dates move, often by several days.", estimate.cycleLength)
    }
}

/// What the page for a doctor says. No name, and nothing that wasn't logged.
struct DoctorWords {
    let span: String?
    /// Start, end, days, and the days until the next start. Newest first.
    let rows: [[String]]
    let summary: String?
    /// "Days noted: heavy flow 2, cramps 5", for the periods on the page.
    let noted: String?
    let hasGap: Bool

    init(_ estimate: Estimate, addsNotes: Bool) {
        // Fewer rows when there are notes, so it stays one page.
        let periods = estimate.journal.periods.suffix(addsNotes && estimate.journal.notes != nil ? 17 : 20)
        span = periods.first.map { say("{0} to {1}", Words.dated($0.start), Words.dated(estimate.today)) }
        rows = periods.reversed().map { period in
            let cycle = estimate.cycles.first { $0.start == period.start }
            return [Words.dated(period.start), period.end.map(Words.dated) ?? say("Not over"), period.length.map(digits) ?? "",
                    cycle.map { "\(digits($0.length))\(estimate.suspectedGaps.contains($0) ? " *" : "")" } ?? say("Now")]
        }
        if let shortest = estimate.shortest, let longest = estimate.longest {
            summary = say("Recent cycles: {0} days, average {1}. Period: about {2}.", shortest == longest ? digits(shortest) : say("{0} to {1}", shortest, longest), estimate.cycleLength, Words.days(estimate.periodDays))
        } else { summary = nil }
        let counts = periods.first.map { estimate.journal.counts(from: $0.start) }
        let all = (counts?.flow ?? []).map { say("{0} flow {1}", $0.0.name, $0.1) } + (counts?.symptoms ?? []).map { "\($0.0.name) \(digits($0.1))" }
        noted = addsNotes && !all.isEmpty ? say("Days noted: {0}.", all.joined(separator: Words.comma)) : nil
        hasGap = !estimate.suspectedGaps.isEmpty
    }
}
