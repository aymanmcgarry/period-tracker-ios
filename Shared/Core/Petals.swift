/// One petal per day of the cycle, and which one is today's.
struct Petals: Equatable {
    enum Part { case period, before, fertile, after }

    let parts: [Part]
    /// 1 is the first petal. Empty when nothing is logged.
    let today: Int?

    init(_ estimate: Estimate) {
        let count = max(15, estimate.cycleLength)
        var bleeding = estimate.periodDays
        if let last = estimate.journal.last { bleeding = last.length ?? max(bleeding, min(estimate.cycleDay ?? 1, Estimate.openPeriodDays)) }
        var fertile: ClosedRange<Int>?
        if estimate.journal.showsFertileWindow, let start = estimate.journal.last?.start, let window = estimate.fertileWindow {
            fertile = (window.lowerBound - start + 1)...(window.upperBound - start + 1)
        }
        parts = (1...count).map { day in
            if day <= bleeding { return .period }
            if let fertile { return fertile.contains(day) ? .fertile : day < fertile.lowerBound ? .before : .after }
            return day <= count / 2 ? .before : .after
        }
        today = estimate.cycleDay.map { min($0, count) }
    }
}
