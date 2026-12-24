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

    private static func days(_ count: Int) -> String { count == 1 ? "1 day" : "\(count) days" }

    var lengthLine: String {
        guard let usualLength else { return "Your first full cycle here. The next report compares with it." }
        let more = length - usualLength
        return more == 0 ? "The same as your usual." : "\(Self.days(abs(more))) \(more > 0 ? "longer" : "shorter") than your usual \(usualLength)."
    }

    var periodLine: String? {
        guard let periodDays else { return nil }
        guard let usualPeriodDays else { return "Your period lasted \(Self.days(periodDays))." }
        let more = periodDays - usualPeriodDays
        return "Your period lasted \(Self.days(periodDays)), " + (more == 0 ? "your usual." : "\(abs(more)) \(more > 0 ? "more" : "fewer") than usual.")
    }

    var timingLine: String {
        daysLate == 0 ? "Your next period came on the expected day."
            : "Your next period came \(Self.days(abs(daysLate))) \(daysLate > 0 ? "after" : "before") the expected day."
    }

    /// Only once there is enough to compare with.
    var placeLine: String? {
        guard earlier.count >= 3, let shortest = earlier.min(), let longest = earlier.max() else { return nil }
        if length > longest { return "The longest of your last \(earlier.count + 1) cycles." }
        if length < shortest { return "The shortest of your last \(earlier.count + 1) cycles." }
        return shortest == longest ? nil : "Within your recent range of \(shortest) to \(longest) days."
    }

    var lines: [String] { [periodLine, timingLine, placeLine].compactMap(\.self) }
}
