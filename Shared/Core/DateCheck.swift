import Foundation

/// Answers "will my period land on these dates?" and finds the nearest dates that look clear.
/// Explained to people on the "How estimates work" screen, so change both together.
extension Estimate {
    enum Answer: Equatable {
        case clear
        /// The expected days miss these dates, but an early or late period would not.
        case close(ClosedRange<Day>)
        case expected(ClosedRange<Day>)
        /// So far ahead that nearly any day could be a period day.
        case tooFar
        case noDates
    }

    static let longestCheck = 60

    /// Days left free on each side of an expected period. Grows with every month ahead and with how much cycles vary.
    func room(_ count: Int) -> Int {
        let lengths = used.map { Double($0.length) }
        // Until three cycles are logged, it counts on three days either way.
        var vary = 3.0
        if lengths.count >= 3 {
            let mean = lengths.reduce(0, +) / Double(lengths.count)
            vary = max(1.5, (lengths.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(lengths.count - 1)).squareRoot())
        }
        let ahead = Double(count), known = Double(max(3, lengths.count))
        return Int((1.3 * vary * (ahead + ahead * ahead / known).squareRoot()).rounded(.up))
    }

    private struct Coming { let days: ClosedRange<Day>, wide: ClosedRange<Day> }

    /// The period going on now, then every expected one until the room around them leaves no clear day.
    private var coming: (periods: [Coming], sureUntil: Day)? {
        guard let last = journal.last, let first = nextPeriod, moment != .longAgo else { return nil }
        var list: [Coming] = []
        let end = last.end ?? max(today, last.start + max(1, periodDays) - 1)
        list.append(Coming(days: last.start...end, wide: last.start...(last.end ?? end + 2)))
        let late = max(0, today - first)
        for count in 1...60 {
            let room = room(count), days = max(1, periodDays)
            let start = expectedStart(count)! + late
            let wide = max(last.start + 1, start - room)...(start + days - 1 + room)
            guard 2 * room + days < cycleLength else { return (list, wide.lowerBound) }
            list.append(Coming(days: start...(start + days - 1), wide: wide))
        }
        return (list, list.last!.wide.upperBound + 1)
    }

    func check(_ dates: ClosedRange<Day>) -> Answer {
        guard let coming else { return .noDates }
        if let hit = coming.periods.first(where: { $0.days.overlaps(dates) }) { return .expected(hit.days) }
        if let near = coming.periods.first(where: { $0.wide.overlaps(dates) }) { return .close(near.days) }
        return dates.upperBound >= coming.sureUntil ? .tooFar : .clear
    }

    /// The same number of days, moved as little as possible: one choice earlier and one later, when there are any.
    func clearDates(near dates: ClosedRange<Day>, through end: Day) -> [ClosedRange<Day>] {
        func first(_ shifts: some Sequence<Int>) -> ClosedRange<Day>? {
            shifts.lazy.map { (dates.lowerBound + $0)...(dates.upperBound + $0) }.first { $0.lowerBound >= today && $0.upperBound <= end && check($0) == .clear }
        }
        return [first((1...Self.longestCheck).map { -$0 }), first(1...Self.longestCheck)].compactMap { $0 }
    }
}
