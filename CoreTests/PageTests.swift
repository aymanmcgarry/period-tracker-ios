import XCTest
@testable import CycleCore

/// What the pages, the widgets and the reminder say, and what is kept. Every date here was worked out by hand.
final class PageTests: XCTestCase {
    private let today = Day(2026, 12, 24)
    private let utc = TimeZone(identifier: "UTC")!
    private let noon = Day(2026, 12, 24).date()

    /// Cycles of 27, 29, 29, 28 and 28 days, so 28.2 on average. The next period is expected on January 9.
    private func five() -> Saved {
        var saved = Saved()
        saved.settings.finishedSetup = true
        saved.journal.usualLength = 28
        for start in [Day(2026, 7, 24), Day(2026, 8, 20), Day(2026, 9, 18), Day(2026, 10, 17), Day(2026, 11, 14), Day(2026, 12, 12)] {
            try! saved.journal.save(Period(start: start, end: start + 4), today: today)
        }
        return saved
    }
    private func with(_ plan: Plan?) -> Saved { var saved = five(); saved.plan = plan; return saved }
    private func after(_ days: Double) -> Date { noon + days * 86_400 }
    private func journal(_ lengths: [Int], days: Int = 5, last: Day = Day(2026, 12, 12)) -> Journal {
        var journal = Journal(), start = last - lengths.reduce(0, +)
        for length in lengths + [0] { try! journal.save(Period(start: start, end: start + days - 1), today: Day(2030, 1, 1)); start = start + length }
        return journal
    }

    // MARK: The plan in Settings

    func testSettingsSaysWhatHappensToThePlan() {
        let until = Day(2027, 1, 20).date()
        XCTAssertEqual(with(Plan(until: until)).planLine(at: noon), "Renews January 20")
        XCTAssertEqual(with(Plan(until: until, renews: false)).planLine(at: noon), "Cancelled. Stays on until January 20.")
        XCTAssertEqual(with(Plan(until: until, paymentProblem: true)).planLine(at: noon), "Apple couldn’t charge your card. Update it in Manage subscription to keep Plus.")
        XCTAssertNil(five().planLine(at: noon), "no plan")
        XCTAssertNil(with(Plan(until: after(-1), renews: false)).planLine(at: noon), "cancelled, and over since yesterday")
        XCTAssertNil(with(Plan(until: after(-4))).planLine(at: noon), "should have renewed, and didn't")
        XCTAssertEqual(with(Plan(until: after(-1))).planLine(at: noon), "Renews December 23", "a renewal this phone hasn't heard about")
    }

    // MARK: Widgets

    func testAWidgetShowsTheDayTheCountAndTheDate() {
        let state = WidgetState(with(Plan(until: after(30))), day: today, at: noon)
        XCTAssertEqual(state.day, 13)
        XCTAssertEqual(state.line, "16 days to go")
        XCTAssertEqual(state.next, "about January 9")
        XCTAssertNil(state.link)
        XCTAssertEqual(state.title, "Day 13")
        XCTAssertEqual(WidgetState().title, "Cyclamen")
        XCTAssertFalse(state.oneColor || state.tinted(false).oneColor)
        XCTAssertTrue(state.tinted(true).oneColor)
        XCTAssertEqual([state.number, WidgetState().number], ["13", "–"])
        XCTAssertEqual([state.ring.now, state.ring.end], [13, 28])
        XCTAssertEqual([WidgetState().ring.now, WidgetState().ring.end], [0, 28])
        let late = WidgetState(with(Plan(until: after(60))), day: Day(2027, 1, 12), at: noon)
        XCTAssertEqual([late.number, "\(late.ring.now)", "\(late.ring.end)"], ["32", "28.0", "28.0"], "a late period fills the circle and no more")
    }

    /// iPhone changes a widget by itself for two weeks, so the plan has to end there without the app being opened.
    func testWidgetsFollowThePlanDayByDay() {
        var saved = with(Plan(until: Day(2026, 12, 28).date(hour: 12, in: utc), renews: false))
        saved.settings.petals = .iris
        let now = today.date(hour: 15, in: utc), list = WidgetState.twoWeeks(saved, from: now, in: utc)
        XCTAssertEqual(list.count, 14)
        XCTAssertEqual(list[0].date, now)
        for ahead in 1..<14 { XCTAssertEqual(list[ahead].date, (today + ahead).date(hour: 0, in: utc)) }
        for (ahead, item) in list.enumerated() {
            let isOn = ahead <= 4
            XCTAssertEqual(item.state.paid, isOn, "\(ahead) days on")
            XCTAssertEqual(item.state.day, isOn ? 13 + ahead : nil)
            XCTAssertEqual(item.state.line, isOn ? "\(16 - ahead) days to go" : "Open the app")
            XCTAssertEqual(item.state.next, isOn ? "about January 9" : nil)
            XCTAssertEqual(item.state.petals, isOn ? .iris : .cyclamen)
            XCTAssertEqual(item.state.link?.absoluteString, isOn ? nil : "cyclamen://widgets")
        }
    }

    func testWidgetsWithoutAPlanOrWithOneThatEnded() {
        for plan in [nil, Plan(until: after(-1), renews: false), Plan(until: after(-4))] {
            for item in WidgetState.twoWeeks(with(plan), from: noon) {
                XCTAssertFalse(item.state.paid)
                XCTAssertNil(item.state.day)
                XCTAssertNil(item.state.next)
                XCTAssertEqual(item.state.line, "Open the app")
            }
        }
        for item in WidgetState.twoWeeks(nil, from: noon) { XCTAssertEqual(item.state.line, "Open the app") }
        let empty = WidgetState(Saved(plan: Plan(until: after(30))), day: today, at: noon)
        XCTAssertNil(empty.estimate)
        XCTAssertEqual(empty.line, "Open the app")
        XCTAssertNil(empty.next)
    }

    func testTheWidgetLineAroundTheExpectedDay() {
        let saved = with(Plan(until: after(400)))
        for (day, line) in [(Day(2027, 1, 7), "2 days to go"), (Day(2027, 1, 8), "1 day to go"), (Day(2027, 1, 9), "Today"), (Day(2027, 1, 10), "1 day over"), (Day(2027, 1, 14), "5 days over"),
                            (Day(2027, 3, 10), "60 days over"), (Day(2027, 3, 11), "Open to update")] {
            XCTAssertEqual(WidgetState(saved, day: day, at: day.date()).line, line, "\(day)")
        }
        XCTAssertNotNil(WidgetState(saved, day: Day(2027, 3, 10), at: noon).day)
        XCTAssertNil(WidgetState(saved, day: Day(2027, 3, 11), at: noon).day, "dates this old say nothing any more")
    }

    /// Where the fertile window is hidden, a widget's flower doesn't show it either.
    func testWidgetsHideTheFertileWindowToo() {
        var saved = with(Plan(until: after(30)))
        XCTAssertTrue(Petals(WidgetState(saved, day: today, at: noon).estimate!).parts.contains(.fertile))
        saved.withoutFertileWindow = true
        XCTAssertFalse(Petals(WidgetState(saved, day: today, at: noon).estimate!).parts.contains(.fertile))
    }

    func testTheSampleWidget() {
        XCTAssertEqual(WidgetState.sample.day, 13)
        XCTAssertEqual(WidgetState.sample.line, "16 days to go")
        XCTAssertFalse(WidgetState().paid, "nothing shows until the file has been read")
    }

    // MARK: The reminder

    /// The next period is expected on January 9, 2027 and, in the second example, on March 2.
    func testTheReminderComesOnTheRightDayAndHour() {
        var january = five()
        january.settings.reminderOn = true
        january.settings.reminderHour = 20
        january.settings.reminderMinute = 45
        var march = january
        march.journal = Journal()
        try! march.journal.save(Period(start: Day(2027, 2, 2), end: Day(2027, 2, 6)), today: Day(2027, 2, 10))
        march.journal.usualLength = 28
        let words = [1: "One day to go.", 2: "Two days to go.", 3: "Three days to go.", 4: "4 days to go.", 5: "5 days to go.", 6: "6 days to go.", 7: "7 days to go."]
        for (saved, now, expected) in [(january, today, [(1, 1, 8), (2, 1, 7), (3, 1, 6), (4, 1, 5), (5, 1, 4), (6, 1, 3), (7, 1, 2)]),
                                       (march, Day(2027, 2, 10), [(1, 3, 1), (2, 2, 28), (3, 2, 27), (4, 2, 26), (5, 2, 25), (6, 2, 24), (7, 2, 23)])] {
            for (before, month, day) in expected {
                var saved = saved
                saved.settings.reminderDaysBefore = before
                let note = saved.reminder(today: now)
                XCTAssertEqual(note?.day, Day(2027, month, day), "\(before) days before")
                XCTAssertEqual(note?.text, words[before])
                let when = note!.when
                XCTAssertTrue((when.year, when.month, when.day, when.hour, when.minute) == (2027, month, day, 20, 45), "\(when)")
                XCTAssertEqual(when.calendar?.identifier, .gregorian, "right on an iPhone that counts in another calendar too")
            }
        }
    }

    func testNoReminderWhenItIsOffOrPast() {
        var saved = five()
        XCTAssertNil(saved.reminder(today: today), "off until someone turns it on")
        saved.settings.reminderOn = true
        XCTAssertEqual(saved.reminder(today: today), ReminderNote(day: Day(2027, 1, 7), hour: 9, minute: 0, text: "Two days to go."), "what it starts with")
        XCTAssertNotNil(saved.reminder(today: Day(2027, 1, 7)))
        XCTAssertNil(saved.reminder(today: Day(2027, 1, 8)))
        saved.journal = Journal()
        XCTAssertNil(saved.reminder(today: today))
    }

    // MARK: Today

    func testEverythingTodaySays() {
        func say(_ day: Day, _ change: (inout Saved) -> Void = { _ in }) -> [String] {
            var saved = five(); change(&saved)
            let w = TodayWords(saved.estimate(today: day))
            return [w.title, w.detail, w.label, w.value, w.button, "\(w.action)", w.foot]
        }
        let start = "My period started", about = "An estimate, not birth control."
        XCTAssertEqual(say(Day(2026, 12, 16)), ["Day 5 of your period", "Started Saturday, December 12", "Next period", "about January 9", "Change dates", "fix", about])
        XCTAssertEqual(say(Day(2026, 12, 20)), ["Fertile window in 2 days", "Estimated Dec 22 to 27", "Next period", "about January 9", start, "start", about])
        XCTAssertEqual(say(Day(2026, 12, 21)), ["Fertile window tomorrow", "Estimated Dec 22 to 27", "Next period", "about January 9", start, "start", about])
        XCTAssertEqual(say(today), ["Fertile window", "Estimated Dec 22 to 27", "Next period", "about January 9", start, "start", about])
        XCTAssertEqual(say(Day(2026, 12, 28)), ["Period in 12 days", "Could be a few days either way", "Next period", "about January 9", start, "start", about])
        XCTAssertEqual(say(Day(2027, 1, 8)), ["Period due tomorrow", "Could be a few days either way", "Next period", "about January 9", start, "start", about])
        XCTAssertEqual(say(Day(2027, 1, 9)), ["Period due today", "Could be a few days either way", "Expected", "about January 9", start, "start", "Tap when it starts, today or later."])
        XCTAssertEqual(say(Day(2027, 1, 10)), ["1 day late", "This is common. Cycles shift.", "Expected", "January 9", start, "start", "If you could be pregnant, a test can tell you."])
        XCTAssertEqual(say(Day(2027, 1, 16))[1], "This is common. Cycles shift.")
        XCTAssertEqual(say(Day(2027, 1, 17)), ["8 days late", "It may help to talk with a doctor.", "Expected", "January 9", start, "start", "If you could be pregnant, a test can tell you."])
        XCTAssertEqual(say(Day(2027, 3, 11)), ["Time to catch up", "Add your latest dates to restart the estimates.", "Last started", "December 12", start, "start", "If your periods have stopped, see a doctor."])
        XCTAssertEqual(say(today) { $0.journal = Journal() }, ["Add your last period", "Then you’ll see where you are.", "", "", "Add my last period", "start", ""])
        XCTAssertEqual(say(today) { $0.withoutFertileWindow = true }, ["Period in 16 days", "Could be a few days either way", "Next period", "about January 9", start, "start", "An estimate. Cycles shift."])
        let open: (inout Saved) -> Void = { try! $0.journal.save(Period(start: Day(2027, 1, 9)), today: Day(2027, 1, 9)) }
        XCTAssertEqual(say(Day(2027, 1, 11), open), ["Day 3 of your period", "Started Saturday, January 9", "Usually lasts", "5 days", "My period ended", "end", "Tap when it’s over. You can fix dates later."])
        XCTAssertEqual(say(Day(2027, 1, 16), open)[1], "Started Saturday, January 9", "day 8")
        XCTAssertEqual(say(Day(2027, 1, 17), open)[1], "It may help to talk with a doctor.", "day 9")
        XCTAssertEqual(say(Day(2027, 1, 23), open), ["Did your period end?", "It started Saturday, January 9", "Next period", "about February 6", "Add the last day", "fix", about])
    }

    func testTheFlower() {
        let petals = Petals(five().estimate(today: today))
        XCTAssertEqual(petals.parts, (1...28).map { $0 <= 5 ? .period : $0 <= 10 ? .before : $0 <= 16 ? .fertile : .after })
        XCTAssertEqual(petals.today, 13)
        XCTAssertEqual(Petals(five().estimate(today: Day(2027, 1, 20))).today, 28, "late: the last petal")
        var saved = five()
        saved.withoutFertileWindow = true
        XCTAssertEqual(Petals(saved.estimate(today: today)).parts, (1...28).map { $0 <= 5 ? .period : $0 <= 14 ? .before : .after })
        saved.journal = Journal()
        XCTAssertNil(Petals(saved.estimate(today: today)).today)
        XCTAssertEqual(Petals(saved.estimate(today: today)).parts.filter { $0 == .period }.count, 5)
        var open = five()
        try! open.journal.save(Period(start: Day(2027, 1, 9)), today: Day(2027, 1, 9))
        for (day, count) in [(Day(2027, 1, 10), 5), (Day(2027, 1, 16), 8), (Day(2027, 1, 30), 14)] {
            XCTAssertEqual(Petals(open.estimate(today: day)).parts.filter { $0 == .period }.count, count, "\(day)")
        }
        var short = five()
        short.journal = journal([15, 15, 15])
        XCTAssertEqual(Petals(short.estimate(today: today)).parts.count, 15)
        short.journal = journal([], last: Day(2026, 12, 12))
        short.journal.usualLength = 10
        XCTAssertEqual(Petals(short.estimate(today: today)).parts.count, 15, "never so few that they no longer make a flower")
    }

    // MARK: What free and the plan show

    func testTheLastMonthInTheCalendar() {
        let on = Plan(until: after(30))
        XCTAssertEqual(five().lastMonth(today: today, now: noon), Month(2027, 1))
        XCTAssertEqual(with(on).lastMonth(today: today, now: noon), Month(2027, 12))
        XCTAssertEqual(with(Plan(until: after(-1), renews: false)).lastMonth(today: today, now: noon), Month(2027, 1), "the plan has ended")
        XCTAssertEqual(Saved().lastMonth(today: today, now: noon), Month(2026, 12))
        XCTAssertEqual(five().lastMonth(today: Day(2027, 2, 3), now: noon), Month(2027, 2), "late, into the next month")
        XCTAssertEqual(five().lastMonth(today: Day(2027, 4, 3), now: noon), Month(2027, 4))
    }

    func testTheMarkForANewReport() {
        var saved = with(Plan(until: after(30)))
        XCTAssertTrue(saved.hasNewReport(today: today, now: noon))
        saved.settings.reportSeen = Day(2026, 10, 17)
        XCTAssertTrue(saved.hasNewReport(today: today, now: noon), "one more since")
        saved.settings.reportSeen = Day(2026, 11, 14)
        XCTAssertFalse(saved.hasNewReport(today: today, now: noon))
        saved.settings.reportSeen = nil
        saved.plan = nil
        XCTAssertFalse(saved.hasNewReport(today: today, now: noon))
        XCTAssertFalse(Saved(plan: Plan(until: after(30))).hasNewReport(today: today, now: noon))
    }

    func testWhenThePaidScreenMayOpenByItself() {
        var saved = five()
        XCTAssertFalse(saved.mayShowPlan(today: today, now: noon), "never looked yet")
        saved.settings.firstVisit = today
        XCTAssertFalse(saved.mayShowPlan(today: today, now: noon), "not on the first day")
        saved.settings.firstVisit = today - 1
        for (day, may) in [(Day(2026, 12, 25), true), (Day(2026, 12, 20), false), (Day(2026, 12, 30), true), (Day(2027, 1, 9), false), (Day(2027, 1, 12), false), (Day(2027, 4, 1), false)] {
            XCTAssertEqual(saved.mayShowPlan(today: day, now: noon), may, "\(day)")
        }
        saved.settings.firstVisit = Day(2026, 12, 1)
        XCTAssertFalse(saved.mayShowPlan(today: Day(2026, 12, 14), now: noon), "during a period")
        XCTAssertTrue(saved.mayShowPlan(today: Day(2026, 12, 18), now: noon))
        saved.settings.planShown = true
        XCTAssertFalse(saved.mayShowPlan(today: today, now: noon), "once ever")
        saved.settings.planShown = nil
        saved.plan = Plan(until: after(30))
        XCTAssertFalse(saved.mayShowPlan(today: today, now: noon))
    }

    func testWhenAppleMayAskForARating() {
        var saved = five()
        XCTAssertTrue(saved.mayAskForRating(today: today))
        saved.settings.ratingAsked = today - 179
        XCTAssertFalse(saved.mayAskForRating(today: today))
        saved.settings.ratingAsked = today - 180
        XCTAssertTrue(saved.mayAskForRating(today: today))
        saved = Saved(journal: journal([28, 28]))
        XCTAssertTrue(saved.mayAskForRating(today: today))
        saved = Saved(journal: journal([28]))
        XCTAssertFalse(saved.mayAskForRating(today: today))
        try! saved.journal.save(Period(start: today), today: today)
        XCTAssertFalse(saved.mayAskForRating(today: today), "the third isn't over")
    }

    // MARK: What is kept

    /// Start, end, and both, the way "Change dates" does it. Then the file is read again.
    func testEveryPartOfAChangedPeriodIsKept() throws {
        let old = Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16))
        for new in [Period(start: Day(2026, 12, 10), end: old.end), Period(start: Day(2026, 12, 14), end: old.end), Period(start: old.start, end: Day(2026, 12, 19)),
                    Period(start: old.start, end: Day(2026, 12, 13)), Period(start: Day(2026, 12, 9), end: Day(2026, 12, 15)), Period(start: old.start)] {
            var saved = five()
            try saved.journal.save(new, replacing: old, today: today)
            let again = try JSONDecoder().decode(Saved.self, from: JSONEncoder().encode(saved))
            XCTAssertEqual(again.journal.periods.count, 6)
            XCTAssertEqual(again.journal.last, new)
            XCTAssertEqual(again.journal.periods.dropLast(), five().journal.periods.dropLast())
        }
    }

    func testEverythingComesBackFromTheFile() throws {
        var saved = five()
        saved.plan = Plan(until: noon, renews: false, paymentProblem: true)
        saved.withoutFertileWindow = true
        saved.setup = SetupAnswers(step: .fertile, start: today - 9, end: today - 5, stillGoing: true, length: 33, knowsLength: false, showsFertile: false)
        saved.settings = Settings(finishedSetup: true, locked: true, reminderOn: true, reminderOffered: true, reminderDaysBefore: 6, reminderHour: 21, reminderMinute: 35, healthOn: true, copyOffered: true,
                                  olderOffered: true, petals: .iris, reportSeen: today - 40, firstVisit: today - 90, planShown: true, ratingAsked: today - 3)
        saved.journal.showsFertileWindow = false
        saved.journal.confirmedGaps = [Day(2026, 12, 12)]
        saved.journal.save(DayNote(day: today, flow: .light, symptoms: [.tired]))
        let data = try JSONEncoder().encode(saved)
        XCTAssertEqual(try JSONDecoder().decode(Saved.self, from: data), saved)
        // Each value by name, so one left out of the comparison would show too.
        let text = String(decoding: data, as: UTF8.self)
        for word in ["\"reminderDaysBefore\":6", "\"reminderHour\":21", "\"reminderMinute\":35", "\"petals\":\"iris\"", "\"locked\":true", "\"planShown\":true", "\"renews\":false", "\"length\":33", "\"usualLength\":28"] {
            XCTAssertTrue(text.contains(word), word)
        }
    }

    func testANewIPhoneStartsWithTheseSettings() {
        XCTAssertEqual(Settings(), Settings(finishedSetup: false, locked: false, reminderOn: false, reminderOffered: false, reminderDaysBefore: 2, reminderHour: 9, reminderMinute: 0, healthOn: false,
                                            copyOffered: false, olderOffered: false, petals: nil, reportSeen: nil, firstVisit: nil, planShown: nil, ratingAsked: nil))
        XCTAssertEqual(SetupAnswers(), SetupAnswers(step: .open, start: nil, end: nil, stillGoing: false, length: 28, knowsLength: true, showsFertile: true))
        XCTAssertTrue(Journal().showsFertileWindow)
    }

    func testTheAnswersFromSetup() {
        var answers = SetupAnswers(step: .fertile, start: Day(2026, 12, 12), end: Day(2026, 12, 15), length: 33, showsFertile: false)
        var saved = Saved(setup: answers)
        saved.finishSetup(answers, today: today)
        XCTAssertEqual(saved.journal.periods, [Period(start: Day(2026, 12, 12), end: Day(2026, 12, 15))])
        XCTAssertEqual(saved.journal.usualLength, 33)
        XCTAssertFalse(saved.journal.showsFertileWindow)
        XCTAssertTrue(saved.settings.finishedSetup)
        XCTAssertNil(saved.setup)
        answers.stillGoing = true; answers.knowsLength = false; answers.showsFertile = true
        saved = Saved()
        saved.finishSetup(answers, today: today)
        XCTAssertEqual(saved.journal.periods, [Period(start: Day(2026, 12, 12))])
        XCTAssertNil(saved.journal.usualLength)
        XCTAssertTrue(saved.journal.showsFertileWindow)
        saved = Saved()
        saved.finishSetup(SetupAnswers(), today: today)
        XCTAssertEqual(saved, Saved(), "nothing was picked")
    }

    func testTappingTheFirstAndLastDay() {
        var picked = PickedDays()
        XCTAssertNil(picked.days)
        picked.tap(today - 5)
        XCTAssertEqual(picked.days, (today - 5)...(today - 5))
        picked.tap(today - 2)
        XCTAssertEqual(picked.days, (today - 5)...(today - 2))
        picked.tap(today - 3)
        XCTAssertEqual(picked, PickedDays(start: today - 3), "a third tap starts over")
        picked.tap(today - 4)
        XCTAssertEqual(picked, PickedDays(start: today - 4), "an earlier day is a new first day")
        picked.tap(today - 4)
        XCTAssertEqual(picked, PickedDays(start: today - 4, end: today - 4), "one day")
    }

    func testTheCountryOfTheAppStoreIsRemembered() {
        var saved = Saved()
        saved.noteStore(nil, region: nil)
        XCTAssertNil(saved.withoutFertileWindow)
        saved.noteStore(nil, region: "DE")
        XCTAssertEqual(saved.withoutFertileWindow, true, "before the App Store has answered")
        saved.noteStore("USA", region: "DE")
        XCTAssertEqual(saved.withoutFertileWindow, false, "the App Store decides")
        saved.noteStore(nil, region: "DE")
        XCTAssertEqual(saved.withoutFertileWindow, false, "offline, the last answer stays")
    }

    func testTheFirstVisit() {
        var saved = Saved()
        saved.noteVisit(today: today)
        XCTAssertNil(saved.settings.firstVisit, "nothing to see yet")
        saved = five()
        saved.noteVisit(today: today)
        saved.noteVisit(today: today + 3)
        XCTAssertEqual(saved.settings.firstVisit, today)
    }

    func testDeletingEverything() {
        var saved = with(Plan(until: noon))
        saved.withoutFertileWindow = true
        saved.settings.petals = .iris
        saved.journal.save(DayNote(day: today, symptoms: [.tired]))
        XCTAssertEqual(saved.erased, Saved(plan: Plan(until: noon), withoutFertileWindow: true))
    }

    func testACopyAddsOnlyWhatIsMissing() {
        var copy = five().journal
        copy.usualLength = 31
        copy.confirmedGaps = [Day(2026, 9, 18)]
        copy.save(DayNote(day: today - 3, symptoms: [.cramps]))
        copy.save(DayNote(day: today, symptoms: [.tired]))
        var saved = Saved()
        XCTAssertTrue(saved.add(copy, today: today) == (6, 2))
        XCTAssertEqual(saved.journal, copy)
        XCTAssertTrue(saved.add(copy, today: today) == (0, 0))
        saved.journal.usualLength = 26
        saved.journal.confirmedGaps = [Day(2026, 8, 20)]
        saved.journal.delete(saved.journal.periods[0])
        XCTAssertTrue(saved.add(copy, today: today) == (1, 0))
        XCTAssertEqual(saved.journal.usualLength, 26, "what is on this iPhone wins")
        XCTAssertEqual(saved.journal.confirmedGaps, [Day(2026, 8, 20), Day(2026, 9, 18)])
    }

    // MARK: Pages of the plan, and the page for a doctor

    func testTheYearAhead() {
        let year = YearAhead(five().estimate(today: today))
        XCTAssertEqual(year.title, "2027")
        XCTAssertEqual(year.items.map(\.month), (1...12).map { Month(2027, $0) })
        // 28.2 days apart, counted from December 12.
        XCTAssertEqual(year.items.map { $0.starts.map(\.description) }, [["2027-01-09"], ["2027-02-06"], ["2027-03-07"], ["2027-04-04"], ["2027-05-02", "2027-05-30"], ["2027-06-27"], ["2027-07-26"],
                                                                        ["2027-08-23"], ["2027-09-20"], ["2027-10-18"], ["2027-11-15"], ["2027-12-14"]])
        XCTAssertEqual(year.periods[0], Day(2027, 1, 9)...Day(2027, 1, 13))
        XCTAssertEqual(year.foot, "These are estimates from your own cycles. Real dates move, often by several days.")
        let later = YearAhead(five().estimate(today: Day(2027, 1, 2)))
        XCTAssertEqual(later.title, "2027 to 2028")
        XCTAssertEqual(YearAhead(five().estimate(today: Day(2026, 11, 30))).title, "2026 to 2027", "only its first month is in the old year")
        XCTAssertEqual(later.items.first?.month, Month(2027, 2))
        XCTAssertEqual(later.items.last?.month, Month(2028, 1))
        // The very last days of the twelfth month count too.
        let late = Estimate(journal([28, 28], last: Day(2026, 12, 23)), today: today)
        XCTAssertEqual(YearAhead(late).items.last?.starts, [Day(2027, 12, 22)])
        let end = Estimate(journal([30, 30], last: Day(2026, 12, 3)), today: today)
        XCTAssertEqual(YearAhead(end).items.last?.starts, [Day(2027, 12, 28)])
        var one = Saved(journal: journal([]))
        one.journal.usualLength = 33
        XCTAssertEqual(YearAhead(one.estimate(today: today)).foot, "These are estimates from a 33 day cycle. Real dates move, often by several days.")
        XCTAssertTrue(YearAhead(Saved().estimate(today: today)).periods.isEmpty)
    }

    func testPatterns() {
        let words = PatternsWords(five().estimate(today: today))!
        XCTAssertEqual(words.range, "27–29")
        XCTAssertEqual(words.periodDays, 5)
        XCTAssertEqual(words.longest, 29)
        XCTAssertEqual(words.bars.map(\.length), [27, 29, 29, 28, 28])
        XCTAssertEqual(words.bars.map(\.start), five().journal.periods.dropLast().map(\.start))
        XCTAssertEqual(words.bars.map(\.periodDays), [5, 5, 5, 5, 5])
        XCTAssertNil(PatternsWords(Estimate(journal([]), today: today)))
        let doctor = "It may help to talk with a doctor.", steady = "Your cycles are close in length, so your estimates are steadier.", rough = "Your cycles vary in length, so your estimates are rougher.", few = "A few more cycles will make this clearer."
        for (lengths, days, range, advice) in [([28, 28, 28], 5, "28", steady), ([28, 28], 5, "28", few), ([24, 24, 24], 5, "24", steady), ([23, 24, 24], 5, "23–24", doctor), ([38, 38, 38], 5, "38", steady),
                                               ([38, 39, 38], 5, "38–39", doctor), ([28, 28, 28], 8, "28", steady), ([28, 28, 28], 9, "28", doctor), ([27, 29, 28], 5, "27–29", steady), ([26, 29, 28], 5, "26–29", rough)] {
            let words = PatternsWords(Estimate(journal(lengths, days: days), today: today))!
            XCTAssertEqual(words.range, range)
            XCTAssertEqual(words.advice, advice, "\(lengths), \(days) days")
        }
        XCTAssertEqual(PatternsWords(Estimate(journal([26, 27, 28, 29, 30, 28]), today: today))!.bars.map(\.length), [27, 28, 29, 30, 28], "five at most")
    }

    func testTheDoctorPage() {
        var saved = five()
        saved.journal.save(DayNote(day: Day(2026, 7, 23), symptoms: [.tired]))
        saved.journal.save(DayNote(day: Day(2026, 7, 24), flow: .heavy, symptoms: [.cramps]))
        saved.journal.save(DayNote(day: Day(2026, 12, 12), flow: .heavy, symptoms: [.cramps, .headache]))
        let words = DoctorWords(saved.estimate(today: today), addsNotes: true)
        XCTAssertEqual(words.span, "Jul 24, 2026 to Dec 24, 2026")
        XCTAssertEqual(words.rows, [["Dec 12, 2026", "Dec 16, 2026", "5", "Now"], ["Nov 14, 2026", "Nov 18, 2026", "5", "28"], ["Oct 17, 2026", "Oct 21, 2026", "5", "28"],
                                    ["Sep 18, 2026", "Sep 22, 2026", "5", "29"], ["Aug 20, 2026", "Aug 24, 2026", "5", "29"], ["Jul 24, 2026", "Jul 28, 2026", "5", "27"]])
        XCTAssertEqual(words.summary, "Recent cycles: 27 to 29 days, average 28. Period: about 5 days.")
        XCTAssertEqual(words.noted, "Days noted: Heavy flow 2, Cramps 2, Headache 1.")
        XCTAssertFalse(words.hasGap)
        XCTAssertNil(DoctorWords(saved.estimate(today: today), addsNotes: false).noted, "turned off")
        XCTAssertNil(DoctorWords(five().estimate(today: today), addsNotes: true).noted)

        saved.journal.delete(saved.journal.periods[2])
        try! saved.journal.save(Period(start: Day(2027, 1, 9)), today: Day(2027, 1, 10))
        let gap = DoctorWords(saved.estimate(today: Day(2027, 1, 10)), addsNotes: true)
        XCTAssertTrue(gap.hasGap)
        XCTAssertEqual(gap.rows[0], ["Jan 9, 2027", "Not over", "", "Now"])
        XCTAssertEqual(gap.rows[4], ["Aug 20, 2026", "Aug 24, 2026", "5", "58 *"])
        XCTAssertEqual(DoctorWords(Estimate(journal([28, 28]), today: today), addsNotes: true).summary, "Recent cycles: 28 days, average 28. Period: about 5 days.")
        XCTAssertNil(DoctorWords(Estimate(journal([]), today: today), addsNotes: true).summary)
        XCTAssertNil(DoctorWords(Estimate(Journal(), today: today), addsNotes: true).span)

        var many = journal(Array(repeating: 28, count: 30))
        XCTAssertEqual(DoctorWords(Estimate(many, today: today), addsNotes: true).rows.count, 20)
        many.save(DayNote(day: today, symptoms: [.tired]))
        XCTAssertEqual(DoctorWords(Estimate(many, today: today), addsNotes: true).rows.count, 17)
        XCTAssertEqual(DoctorWords(Estimate(many, today: today), addsNotes: false).rows.count, 20)
    }

    // MARK: Sentences

    func testDatesInWords() {
        XCTAssertEqual(Words.short(today), "Dec 24")
        XCTAssertEqual(Words.medium(today), "Thu, Dec 24")
        XCTAssertEqual(Words.long(today), "December 24")
        XCTAssertEqual(Words.full(today), "Thursday, December 24")
        XCTAssertEqual(Words.dated(today), "Dec 24, 2026")
        XCTAssertEqual(Words.weekday(today), "Thursday")
        XCTAssertEqual(Words.month(Month(2027, 1)), "January")
        XCTAssertEqual(Words.shortMonth(Month(2027, 1)), "Jan")
        XCTAssertEqual(Words.monthAndYear(Month(2027, 1)), "January 2027")
        XCTAssertEqual(Words.range(today...today), "Dec 24")
        XCTAssertEqual(Words.range(Day(2026, 12, 22)...Day(2026, 12, 27)), "Dec 22 to 27")
        XCTAssertEqual(Words.range(Day(2026, 12, 28)...Day(2027, 1, 2)), "Dec 28 to Jan 2")
        XCTAssertEqual(Words.days(1), "1 day")
        XCTAssertEqual(Words.days(2), "2 days")
        XCTAssertEqual(Words.atStart("lunes"), "Lunes")
    }

    func testProblemsAndTripsInWords() {
        let period = Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16))
        XCTAssertEqual(Words.problem(.inTheFuture), "That day hasn’t happened yet.")
        XCTAssertEqual(Words.problem(.endBeforeStart), "The last day is before the first day.")
        XCTAssertEqual(Words.problem(.tooLong), "That is over 30 days. Check the dates.")
        XCTAssertEqual(Words.problem(.overlaps(period)), "That overlaps the period on Dec 12 to 16.")
        XCTAssertEqual(Words.problem(.overlaps(Period(start: today))), "That overlaps the period on Dec 24.")
        XCTAssertEqual(Words.problem(.stillGoing(period)), "The period from Dec 12 is still open. Add its last day first.")
        let days = Day(2027, 1, 9)...Day(2027, 1, 13)
        for (answer, title, detail, offers) in [(Estimate.Answer.clear, "Looks clear", "No period is expected then, even if it comes a little early or late.", false),
                                                (.close(days), "Close call", "Your period is expected Jan 9 to 13. A little early or late, and it touches these dates.", true),
                                                (.expected(days), "Your period is likely then", "Expected Jan 9 to 13.", true),
                                                (.tooFar, "Too far ahead to say", "Cycles shift a little every month. Check again closer to the date.", false),
                                                (.noDates, "Add your last period", "Then you’ll see where you are.", false)] {
            let words = DatesWords(answer)
            XCTAssertEqual(words.title, title)
            XCTAssertEqual(words.detail, detail)
            XCTAssertEqual(words.offersOthers, offers)
        }
        XCTAssertEqual(DayNote.Flow.allCases.map(\.name), ["Light", "Medium", "Heavy"])
        XCTAssertEqual(DayNote.Symptom.allCases.map(\.name), ["Cramps", "Headache", "Backache", "Bloating", "Tired", "Low mood"])
        XCTAssertEqual(PetalColor.allCases.map(\.name), ["Cyclamen", "Iris"])
    }
}
