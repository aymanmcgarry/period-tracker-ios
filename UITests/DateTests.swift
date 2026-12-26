import XCTest

/// Every page that names a date names the same ones. The dates are worked out here a second time, without the app's own code.
final class DateTests: PlanRobot {
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }()
    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date { calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))! }
    private static func add(_ days: Int, to date: Date) -> Date { calendar.date(byAdding: .day, value: days, to: date)! }
    private func words(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.calendar = Self.calendar
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    /// The periods in the "five" example. Five days each, and 28.2 days apart on average.
    private static let logged = [day(2026, 7, 24), day(2026, 8, 20), day(2026, 9, 18), day(2026, 10, 17), day(2026, 11, 14), day(2026, 12, 12)]
    private static let ahead = (1...13).map { add((Int((28.2 * Double($0)).rounded())), to: logged[5]) }

    private func labels(_ app: XCUIApplication, _ value: String, _ month: String) -> Set<String> {
        Set(app.buttons.matching(NSPredicate(format: "value BEGINSWITH %@ AND label CONTAINS %@", value, " \(month) ")).allElementsBoundByIndex.map(\.label))
    }

    private func days(of starts: [Date], in month: Date) -> Set<String> {
        Set(starts.flatMap { start in (0..<5).map { Self.add($0, to: start) } }.filter { Self.calendar.isDate($0, equalTo: month, toGranularity: .month) }.map { words($0, "EEEE, MMMM d") })
    }

    func testTodayTheCalendarAndTheWidgetsAgree() {
        let app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        need(app.staticTexts["Fertile window"], 30)
        need(app.staticTexts["Thursday, December 24"])
        need(app.staticTexts["Estimated Dec 22 to 27"])
        need(text(app, "about January 9"))
        need(text(app, "Day 13 of a cycle of about 28 days"))
        openCalendar(app)
        XCTAssertEqual(labels(app, "Period", "December"), days(of: [Self.logged[5]], in: Self.day(2026, 12, 1)))
        XCTAssertEqual(labels(app, "Fertile", "December"), Set((22...27).map { words(Self.day(2026, 12, $0), "EEEE, MMMM d") + ($0 == 24 ? ", today" : "") }))
        let last = app.buttons["Sunday, January 31"]
        reach(app, last, above: app.buttons["Today"], clear: 56)
        XCTAssertEqual(labels(app, "Period expected", "January"), days(of: [Self.ahead[0]], in: Self.day(2027, 1, 1)))
        // The window before February 6.
        XCTAssertEqual(labels(app, "Fertile", "January"), Set((19...24).map { words(Self.day(2027, 1, $0), "EEEE, MMMM d") }))
        app.launchArguments += ["-widgets"]
        app.launch()
        for word in ["Day 13", "16 days to go", "about January 9"] { need(text(app, word), 30) }
    }

    func testTheYearSaysTheSameAsPlanAroundIt() {
        let app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        openPlanAround(app)
        for index in 0..<13 {
            let month = Self.calendar.date(byAdding: .month, value: index, to: Self.day(2026, 12, 1))!
            need(app.staticTexts[words(month, "MMMM yyyy")])
            // The calendar lies behind this page and has December 2026 as "Period".
            XCTAssertEqual(labels(app, "Period expected", words(month, "MMMM")), days(of: Self.logged + Self.ahead, in: month), words(month, "MMMM yyyy"))
            if index < 12 { front(app, "Month after").tap() }
        }
        front(app, "Close").tap()
        for _ in 0..<3 where !app.buttons["Next 12 months"].isHittable { app.swipeDown() }
        app.buttons["Next 12 months"].tap()
        need(app.staticTexts["2027"])
        for index in 1...12 {
            let month = Self.calendar.date(byAdding: .month, value: index, to: Self.day(2026, 12, 1))!
            let starts = Self.ahead.filter { Self.calendar.isDate($0, equalTo: month, toGranularity: .month) }.map { words($0, "MMMM d") }
            let said = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", words(month, "MMMM"))).allElementsBoundByIndex.compactMap { $0.value as? String }.filter { !$0.isEmpty }
            XCTAssertEqual(said, [starts.isEmpty ? "No period expected to start" : "Period expected around \(starts.joined(separator: " and "))"], words(month, "MMMM"))
        }
        need(app.staticTexts["These are estimates from your own cycles. Real dates move, often by several days."])
        picture("83-year")
    }

    func testReportsPatternsAndTheDoctorPageMatchWhatWasLogged() {
        let app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(text(app, "27–29"))
        need(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH '5' AND label CONTAINS 'days, period'")).firstMatch)
        let cycles = (0..<5).map { (start: Self.logged[$0], end: Self.add(-1, to: Self.logged[$0 + 1]), next: Self.logged[$0 + 1]) }
        func length(_ index: Int) -> Int { Self.calendar.dateComponents([.day], from: cycles[index].start, to: cycles[index].next).day! }
        func span(_ index: Int) -> String {
            let same = Self.calendar.isDate(cycles[index].start, equalTo: cycles[index].end, toGranularity: .month)
            return "\(words(cycles[index].start, "MMM d")) to \(words(cycles[index].end, same ? "d" : "MMM d"))"
        }
        need(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Your last cycle' AND label CONTAINS %@ AND label CONTAINS %@", span(4), "\(length(4)) days")).firstMatch)
        for index in 0..<5 {
            let bar = app.descendants(matching: .any)["\(words(cycles[index].start, "MMMM")), \(length(index)) days"].firstMatch
            reach(app, bar, above: app.buttons["Today"])
        }
        app.buttons["Today"].tap()
        app.buttons["Patterns"].tap()
        app.buttons["All 5 cycle reports"].tap()
        need(app.staticTexts["Cycle reports"])
        for index in (0..<5).reversed() {
            let card = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@ AND label CONTAINS %@ AND label CONTAINS 'Your period lasted 5 days'", words(cycles[index].start, "MMMM"), span(index), "\(length(index)) days")).firstMatch
            reach(app, card)
        }
        front(app, "Close").tap()
        tapAboveTabs(app, "Page for my doctor")
        need(app.buttons["Share or print"])
        need(text(app, "Jul 24, 2026 to Dec 24, 2026"))
        need(text(app, "Recent cycles: 27 to 29 days, average 28. Period: about 5 days."))
        for (index, start) in Self.logged.enumerated() {
            let from = words(start, "MMM d, yyyy"), to = words(Self.add(4, to: start), "MMM d, yyyy")
            let line = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@ AND label ENDSWITH %@", from, to, index == 5 ? "Now" : "\(length(index))")).firstMatch
            XCTAssertTrue(line.exists, "\(from) to \(to)")
        }
        picture("83-doctor")
    }

    /// Logging, step by step, with the dates each page then names.
    func testLoggingNamesTheRightDays() {
        let app = open("-demo", "five", "-today", "2027-01-12")
        need(app.staticTexts["3 days late"], 30)
        need(text(app, "January 9"))
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        need(text(app, "Jan 11"))
        need(text(app, "Jan 12"))
        app.buttons["Save start date"].tap()
        need(app.staticTexts["Day 1 of your period"])
        need(app.staticTexts["Started Tuesday, January 12"])
        reopen(app, today: "2027-01-15")
        need(app.staticTexts["Day 4 of your period"], 30)
        need(app.staticTexts["Started Tuesday, January 12"])
        app.buttons["My period ended"].tap()
        need(app.staticTexts["Saved. 4 days."])
        need(text(app, "Tue, Jan 12"))
        need(text(app, "Fri, Jan 15"))
        // Six cycles of 27, 29, 29, 28, 28 and 31 days make 28.7, so 29 days on.
        need(text(app, "about Feb 10"))
        picture("83-log-the-end")
        app.buttons["Done"].tap()
        need(text(app, "February 10"))
    }

    func testAnswersForATripNameTheRightDays() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        openPlanAround(app)
        app.buttons["Month after"].tap()
        for (first, last, dates, title, detail) in [
            ("Saturday, January 9", "Tuesday, January 12", "Jan 9 to 12", "Your period is likely then", "Expected Jan 9 to 13."),
            ("Thursday, January 14", "Friday, January 15", "Jan 14 to 15", "Close call", "Your period is expected Jan 9 to 13."),
            ("Monday, January 18", "Wednesday, January 20", "Jan 18 to 20", "Looks clear", "No period is expected then"),
        ] {
            for _ in 0..<3 where !front(app, first).isHittable { app.swipeDown() }
            front(app, first).tap()
            front(app, last).tap()
            need(app.staticTexts[dates])
            need(app.staticTexts[title])
            need(text(app, detail))
        }
    }

    /// Settings tells a plan that renews from one that was cancelled and one that is over, with the real date, 30 days from now in the example.
    func testWhatSettingsSaysAboutThePlan() {
        let date = words(Date.now + 30 * 86_400, "MMMM d")
        for (plan, says) in [("-paid", "Renews \(date)"), ("-cancelled", "Cancelled. Stays on until \(date)."), ("-plan-ended", nil)] {
            let app = open("-demo", "five", plan, "-today", "2026-12-24")
            need(app.buttons["Settings"], 30)
            app.buttons["Settings"].tap()
            need(app.staticTexts["Settings"])
            for word in ["Renews ", "Stays on until"] { XCTAssertEqual(text(app, word).exists, says?.contains(word) ?? false, "\(plan): \(word)") }
            if let says { need(text(app, says)) }
            XCTAssertEqual(row(app, "Manage subscription").exists, says != nil, plan)
            XCTAssertEqual(row(app, "Restore purchase").exists, says == nil, plan)
        }
    }
}
