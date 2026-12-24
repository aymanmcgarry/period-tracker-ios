import Foundation

/// One finished cycle next to the person's own earlier ones. It counts and compares, and never says what a difference means.
struct CycleReport: Equatable, Identifiable {
    let start: Day
    let end: Day
    let length: Int
    let periodDays: Int?
    /// Averages of up to six cycles before this one. Empty for the first.
    let usualLength: Int?
    let usualPeriodDays: Int?
    /// Lengths of the cycles it is compared with.
    let earlier: [Int]
    /// How many days after the expected day the next period came. Below zero is early.
    let daysLate: Int

    var id: Day { start }

    /// Newest first. Cycles with a period probably missing are left out, the same as in the average.
    static func all(_ estimate: Estimate) -> [CycleReport] {
        let cycles = estimate.cycles.filter { $0.length >= 15 && !estimate.suspectedGaps.contains($0) }
        return cycles.indices.map { index in
            let cycle = cycles[index], before = cycles[..<index].suffix(Estimate.recentCycles)
            let average = before.isEmpty ? nil : mean(before.map(\.length))
            let periods = before.compactMap(\.periodDays)
            let expected = Int((average ?? Double(estimate.journal.usualLength ?? Estimate.defaultLength)).rounded())
            return CycleReport(start: cycle.start, end: cycle.nextStart - 1, length: cycle.length, periodDays: cycle.periodDays,
                               usualLength: average.map { Int($0.rounded()) }, usualPeriodDays: periods.isEmpty ? nil : Int(mean(periods).rounded()),
                               earlier: before.map(\.length), daysLate: cycle.length - expected)
        }.reversed()
    }

    private static func mean(_ numbers: [Int]) -> Double { Double(numbers.reduce(0, +)) / Double(numbers.count) }

    var lengthLine: String {
        guard let usualLength else { return say("Your first full cycle here. The next report compares with it.") }
        let more = length - usualLength
        if more == 0 { return say("The same as your usual.") }
        return more > 0 ? say(more, one: "1 day longer than your usual {1}.", many: "{0} days longer than your usual {1}.", usualLength)
            : say(-more, one: "1 day shorter than your usual {1}.", many: "{0} days shorter than your usual {1}.", usualLength)
    }

    var periodLine: String? {
        guard let periodDays else { return nil }
        let lasted = say(periodDays, one: "Your period lasted 1 day", many: "Your period lasted {0} days")
        guard let usualPeriodDays else { return say("{0}.", lasted) }
        let more = periodDays - usualPeriodDays
        return more == 0 ? say("{0}, your usual.", lasted) : more > 0 ? say("{0}, {1} more than usual.", lasted, more) : say("{0}, {1} fewer than usual.", lasted, -more)
    }

    var timingLine: String {
        if daysLate == 0 { return say("Your next period came on the expected day.") }
        return daysLate > 0 ? say(daysLate, one: "Your next period came 1 day after the expected day.", many: "Your next period came {0} days after the expected day.")
            : say(-daysLate, one: "Your next period came 1 day before the expected day.", many: "Your next period came {0} days before the expected day.")
    }

    /// Only once there is enough to compare with.
    var placeLine: String? {
        guard earlier.count >= 3, let shortest = earlier.min(), let longest = earlier.max() else { return nil }
        if length > longest { return say("The longest of your last {0} cycles.", earlier.count + 1) }
        if length < shortest { return say("The shortest of your last {0} cycles.", earlier.count + 1) }
        return shortest == longest ? nil : say("Within your recent range of {0} to {1} days.", shortest, longest)
    }

    var lines: [String] { [periodLine, timingLine, placeLine].compactMap(\.self) }
}
