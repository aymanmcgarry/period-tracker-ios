import Foundation

struct Settings: Codable, Equatable {
    var finishedSetup = false
    var locked = false
    var reminderOn = false
    var reminderOffered = false
    var reminderDaysBefore = 2
    var reminderHour = 9
    var reminderMinute = 0
    var healthOn = false
    var copyOffered = false
    var olderOffered = false
    var petals: PetalColor?
    /// The first day of the newest cycle report they have opened.
    var reportSeen: Day?
    /// The day they first saw their cycle on Today.
    var firstVisit: Day?
    /// The paid screen has been open, whoever opened it.
    var planShown: Bool?
    /// The last day Apple’s rating question was asked for.
    var ratingAsked: Day?
}

/// The answers given so far, so closing the app halfway through setup loses nothing.
struct SetupAnswers: Codable, Equatable {
    enum Step: String, Codable { case open, dates, length, fertile }
    var step = Step.open
    var start: Day?
    var end: Day?
    var stillGoing = false
    var length = Estimate.defaultLength
    var knowsLength = true
    var showsFertile = true
}

/// Everything the app keeps, in one small file.
/// Anything added after version 1.0 must be optional, or files from older versions stop opening.
struct Saved: Codable, Equatable {
    var journal = Journal()
    var settings = Settings()
    var plan: Plan?
    var setup: SetupAnswers?
    /// Set from the country of their App Store. Nothing until the App Store has answered once.
    var withoutFertileWindow: Bool?

    /// The journal every estimate starts from.
    var shownJournal: Journal {
        var shown = journal
        if withoutFertileWindow == true { shown.showsFertileWindow = false }
        return shown
    }
    func isPaid(at now: Date) -> Bool { plan?.isOn(at: now) ?? false }
    func petals(at now: Date) -> PetalColor { .shown(chosen: settings.petals, paid: isPaid(at: now)) }
    func estimate(today: Day) -> Estimate { Estimate(shownJournal, today: today) }
}

/// Two taps on a month: the first and the last day.
struct PickedDays: Equatable {
    var start: Day?
    var end: Day?

    /// First tap is the first day, second tap the last day, a third starts over.
    mutating func tap(_ day: Day) {
        if let first = start, end == nil, day >= first { end = day } else { start = day; end = nil }
    }

    /// One tapped day already counts.
    var days: ClosedRange<Day>? { start.map { $0...(end ?? $0) } }
}

// MARK: What free and the plan show

extension Saved {
    /// The last month Calendar and "Plan around it" open: the one with the next expected period, or twelve months ahead with the plan.
    func lastMonth(today: Day, now: Date) -> Month {
        let free = estimate(today: today).freeThrough
        return isPaid(at: now) ? max(Month(today).advanced(by: 12), free) : free
    }

    func hasNewReport(today: Day, now: Date) -> Bool {
        guard isPaid(at: now), let newest = CycleReport.all(estimate(today: today)).first else { return false }
        return settings.reportSeen.map { newest.start > $0 } ?? true
    }

    /// The paid screen opens by itself once ever: on a later day than the first look, and never when they may be worried or have something to log.
    func mayShowPlan(today: Day, now: Date) -> Bool {
        guard !isPaid(at: now), settings.planShown != true, let first = settings.firstVisit, first < today else { return false }
        return switch estimate(today: today).moment { case .beforeWindow, .fertile, .waiting: true; default: false }
    }

    /// Apple's own rating question, right after someone logs the end of a period. From the third one they have finished, at most every 180 days.
    func mayAskForRating(today: Day) -> Bool {
        journal.periods.filter { $0.end != nil }.count >= 3 && settings.ratingAsked.map { today - $0 >= 180 } ?? true
    }
}

// MARK: Changes

extension Saved {
    /// Offline, the last answer stays. Before the first one, the iPhone’s own region decides.
    mutating func noteStore(_ country: String?, region: String?) {
        guard let code = country ?? (withoutFertileWindow == nil ? region : nil) else { return }
        withoutFertileWindow = StoreCountry.hidesFertileWindow(code)
    }

    mutating func noteVisit(today: Day) { if settings.firstVisit == nil, !journal.periods.isEmpty { settings.firstVisit = today } }

    /// Turns the answers from setup into the first period and its settings.
    mutating func finishSetup(_ answers: SetupAnswers, today: Day) {
        guard let start = answers.start else { return }
        journal.usualLength = answers.knowsLength ? answers.length : nil
        journal.showsFertileWindow = answers.showsFertile
        settings.finishedSetup = true
        setup = nil
        // Checked when the days were picked. If the phone's date has gone back since, Today asks for them again.
        try? journal.save(Period(start: start, end: answers.stillGoing ? nil : answers.end), today: today)
    }

    /// Adds what a saved copy has and this iPhone doesn't, and says how much went in.
    mutating func add(_ copy: Journal, today: Day) -> (periods: Int, notes: Int) {
        let periods = journal.merge(copy.periods, today: today)
        journal.usualLength = journal.usualLength ?? copy.usualLength
        journal.confirmedGaps.formUnion(copy.confirmedGaps)
        return (periods, journal.merge(copy.notes ?? [], today: today))
    }

    /// Everything someone typed in is gone. What they paid for stays, and so does the country's rule.
    var erased: Saved { Saved(plan: plan, withoutFertileWindow: withoutFertileWindow) }
}
