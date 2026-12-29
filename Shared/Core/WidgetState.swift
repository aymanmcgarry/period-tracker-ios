import Foundation

/// What the widgets draw. They sit where anyone can see them, so they never say what is being counted.
struct WidgetState {
    var estimate: Estimate?
    var paid = false
    var petals = PetalColor.cyclamen
    var oneColor = false

    static let sample: WidgetState = {
        var journal = Journal()
        try? journal.save(Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16)), today: Day(2026, 12, 24))
        return WidgetState(estimate: Estimate(journal, today: Day(2026, 12, 24)), paid: true)
    }()

    var day: Int? { paid && estimate?.moment != .longAgo ? estimate?.cycleDay : nil }
    /// "Day 13", the same on every widget.
    var title: String { day.map { say("Day {0}", $0) } ?? "Cyclamen" }
    /// The day alone, inside the round one.
    var number: String { day.map(digits) ?? "–" }
    /// How far around the round widget goes: never past a whole circle, however late a period is.
    var ring: (now: Double, end: Double) {
        let length = max(1, estimate?.cycleLength ?? 28)
        return (Double(min(day ?? 0, length)), Double(length))
    }
    /// Widgets never sell anything. Tapping one without a plan explains it inside the app.
    var line: String { paid ? estimate.map(Words.quiet) ?? say("Open the app") : say("Open the app") }
    /// "about January 9", under the day on the wider widget.
    var next: String? { day == nil ? nil : estimate?.nextPeriod.map { say("about {0}", Words.long($0)) } }
    var link: URL? { paid ? nil : URL(string: "cyclamen://widgets") }

    /// The same day for an iPhone that paints widgets in one color.
    func tinted(_ on: Bool) -> WidgetState {
        var state = self
        state.oneColor = on
        return state
    }
}

extension WidgetState {
    /// What a widget shows on `day`. The plan counts at that moment, because a widget keeps changing by itself long after the app was last open.
    init(_ saved: Saved, day: Day, at date: Date) {
        self.init(estimate: saved.journal.periods.isEmpty ? nil : saved.estimate(today: day), paid: saved.isPaid(at: date), petals: saved.petals(at: date))
    }

    /// One picture a day for two weeks: now, and then at every midnight. The app starts it over whenever a date changes.
    static func twoWeeks(_ saved: Saved?, from now: Date, in timeZone: TimeZone = .current) -> [(date: Date, state: WidgetState)] {
        let today = Day(now, in: timeZone)
        return (0..<14).map { ahead in
            let date = ahead == 0 ? now : (today + ahead).date(hour: 0, in: timeZone)
            return (date, saved.map { WidgetState($0, day: today + ahead, at: date) } ?? WidgetState())
        }
    }
}
