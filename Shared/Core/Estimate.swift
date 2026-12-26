import Foundation

/// The date math. Explained to people on the "How estimates work" screen, so change both together.
struct Estimate {
    static let defaultLength = 28
    static let defaultPeriodDays = 5
    static let recentCycles = 6
    static let fertileDays = 6
    /// The fertile window's last day falls this many days before the next expected period.
    static let daysAfterWindow = 13
    /// After this many days an open period is treated as one whose end was forgotten.
    static let openPeriodDays = 14

    struct Cycle: Equatable {
        let start: Day
        let nextStart: Day
        let periodDays: Int?
        var length: Int { nextStart - start }
    }

    let journal: Journal
    let today: Day
    /// Every finished cycle, oldest first.
    let cycles: [Cycle]
    /// Finished cycles that look like a period was never logged in between.
    let suspectedGaps: [Cycle]
    /// The cycles the average uses.
    let used: [Cycle]

    init(_ journal: Journal, today: Day) {
        self.journal = journal
        self.today = today
        cycles = zip(journal.periods, journal.periods.dropFirst()).map {
            Cycle(start: $0.start, nextStart: $1.start, periodDays: $0.length)
        }
        let lengths = cycles.map(\.length).sorted()
        let typical = lengths.count >= 3 ? lengths[(lengths.count - 1) / 2] : journal.usualLength ?? Self.defaultLength
        let gaps = cycles.filter { $0.length >= 45 && $0.length * 4 >= typical * 7 && !journal.confirmedGaps.contains($0.nextStart) }
        suspectedGaps = gaps
        // Bleeding again within two weeks is not a new cycle.
        used = Array(cycles.filter { $0.length >= 15 && !gaps.contains($0) }.suffix(Self.recentCycles))
    }

    /// Average cycle length, kept unrounded so 12 months of dates don't drift.
    var average: Double {
        guard !used.isEmpty else { return Double(journal.usualLength ?? Self.defaultLength) }
        return Double(used.map(\.length).reduce(0, +)) / Double(used.count)
    }

    var cycleLength: Int { Int(average.rounded()) }
    var usesOwnDates: Bool { !used.isEmpty }
    var shortest: Int? { used.map(\.length).min() }
    var longest: Int? { used.map(\.length).max() }

    var periodDays: Int {
        let lengths = journal.periods.compactMap(\.length).suffix(Self.recentCycles)
        guard !lengths.isEmpty else { return Self.defaultPeriodDays }
        return Int((Double(lengths.reduce(0, +)) / Double(lengths.count)).rounded())
    }

    /// Days added on each side of the fertile window when cycle lengths vary.
    var extraDays: Int {
        guard let shortest, let longest else { return 0 }
        return min(5, max(0, (longest - shortest - 1) / 2))
    }

    // MARK: This cycle

    var cycleDay: Int? { journal.last.map { today - $0.start + 1 } }

    /// When the next period was first expected. Stays put if it is late.
    var nextPeriod: Day? { expectedStart(1) }

    func expectedStart(_ count: Int) -> Day? {
        journal.last.map { $0.start + Int((average * Double(count)).rounded()) }
    }

    var fertileWindow: ClosedRange<Day>? { nextPeriod.map(window(before:)) }

    private func window(before next: Day) -> ClosedRange<Day> {
        let end = next - Self.daysAfterWindow
        return (end - (Self.fertileDays - 1) - extraDays)...(end + extraDays)
    }

    enum Moment: Equatable {
        case nothingLogged
        case period(day: Int)
        /// The last period was never marked as over.
        case endForgotten
        case beforeWindow(days: Int)
        case fertile
        case waiting(days: Int)
        case due
        case late(days: Int)
        /// So late that the old dates say nothing any more.
        case longAgo
    }

    var moment: Moment {
        guard let last = journal.last, let next = nextPeriod, let window = fertileWindow, let day = cycleDay else { return .nothingLogged }
        if last.end == nil {
            return day <= Self.openPeriodDays ? .period(day: day) : .endForgotten
        }
        if let end = last.end, today <= end { return .period(day: day) }
        if today - next > 60 { return .longAgo }
        if today > next { return .late(days: today - next) }
        if today == next { return .due }
        if journal.showsFertileWindow {
            if today < window.lowerBound { return .beforeWindow(days: window.lowerBound - today) }
            if today <= window.upperBound { return .fertile }
        }
        return .waiting(days: next - today)
    }

    // MARK: Ahead

    struct Ahead: Equatable {
        let period: ClosedRange<Day>
        let fertile: ClosedRange<Day>
    }

    /// Expected periods and the fertile window before each one. A late period moves everything after it.
    func ahead(through end: Day) -> [Ahead] {
        guard let last = journal.last, let first = nextPeriod, moment != .longAgo else { return [] }
        let shift = max(0, today - first)
        var result: [Ahead] = []
        for count in 1...60 {
            let start = last.start + Int((average * Double(count)).rounded()) + shift
            let fertile = count == 1 ? window(before: first) : window(before: start)
            guard min(start, fertile.lowerBound) <= end else { break }
            result.append(Ahead(period: start...(start + max(1, periodDays) - 1), fertile: fertile))
        }
        return result
    }

    enum Mark: Equatable { case logged, expected, fertile, none }

    /// What each day in a range shows on the calendar. Logged days always win over estimates.
    func marks(in range: ClosedRange<Day>) -> [Day: Mark] {
        var marks: [Day: Mark] = [:]
        for next in ahead(through: range.upperBound) {
            if journal.showsFertileWindow { for day in next.fertile where range.contains(day) { marks[day] = .fertile } }
            for day in next.period where range.contains(day) { marks[day] = .expected }
        }
        for period in journal.periods {
            let days = journal.days(of: period, today: today)
            for day in days where range.contains(day) { marks[day] = .logged }
        }
        return marks
    }

    /// Free covers every month up to the one with the next expected period.
    var freeThrough: Month {
        guard let next = nextPeriod, moment != .longAgo else { return Month(today) }
        return Month(max(today, next))
    }

    /// The reminder's day, if it is still ahead.
    func reminderDay(daysBefore: Int) -> Day? {
        guard let next = nextPeriod, next - daysBefore >= today else { return nil }
        return next - daysBefore
    }
}
