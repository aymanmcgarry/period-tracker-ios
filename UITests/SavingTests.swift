import XCTest

/// Everything someone chooses is there again after the app was closed, and the pages use it.
final class SavingTests: PlanRobot {
    /// VoiceOver reads the big number and its two buttons as one thing, so the taps go to its two ends.
    private func setLength(_ app: XCUIApplication, taps: Int, longer: Bool, says days: String, line: UInt = #line) {
        let length = app.descendants(matching: .any)["Usual cycle length"].firstMatch
        need(length, line: line)
        for _ in 0..<taps { length.coordinate(withNormalizedOffset: CGVector(dx: longer ? 0.92 : 0.08, dy: 0.5)).tap() }
        sleep(1)
        XCTAssertEqual(length.value as? String, days, line: line)
    }

    private func setUpTo(_ app: XCUIApplication, ends: Bool = true) {
        need(app.buttons["Add my last period"], 30)
        app.buttons["Add my last period"].tap()
        app.buttons["Saturday, December 12"].tap()
        if ends { app.buttons["Wednesday, December 16"].tap(); app.buttons["Save"].tap() } else { app.buttons["It hasn’t ended yet"].tap() }
    }

    private func openSettings(_ app: XCUIApplication) {
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        need(app.staticTexts["Settings"])
        sleep(1)
    }

    private func openCalendarPastTheOffer(_ app: XCUIApplication) {
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        if app.buttons["Continue"].waitForExistence(timeout: 3) { front(app, "Not now").tap() }
        needMonthOnTop(app, "December")
    }

    func testTheAnswersFromSetupAreKept() {
        let app = open("-fresh", "-today", "2026-12-24")
        setUpTo(app)
        setLength(app, taps: 5, longer: true, says: "33 days")
        app.buttons["Continue"].tap()
        need(row(app, "No, just my period"))
        row(app, "No, just my period").tap()
        app.buttons["Show my cycle"].tap()
        for _ in 0..<2 {
            // December 12 and 33 days is January 14.
            need(app.staticTexts["Period in 21 days"], 30)
            need(text(app, "about January 14"))
            need(text(app, "Day 13 of a cycle of about 33 days"))
            openSettings(app)
            need(text(app, "33 days"))
            XCTAssertEqual(toggle(app, "Show fertile window").value as? String, "0")
            front(app, "Close").tap()
            openCalendarPastTheOffer(app)
            let first = app.buttons["Thursday, January 14"]
            reach(app, first, above: app.buttons["Today"], clear: 56)
            XCTAssertEqual(first.value as? String, "Period expected")
            XCTAssertNotEqual(app.buttons["Wednesday, January 13"].value as? String, "Period expected")
            XCTAssertEqual(app.buttons.matching(NSPredicate(format: "value == 'Fertile, estimated'")).count, 0)
            reopen(app, today: "2026-12-24")
        }
    }

    func testAShortCycleAndNotBeingSureAreKept() {
        var app = open("-fresh", "-today", "2026-12-24")
        setUpTo(app)
        setLength(app, taps: 4, longer: false, says: "24 days")
        app.buttons["Continue"].tap()
        need(app.buttons["Show my cycle"])
        app.buttons["Show my cycle"].tap()
        // December 12 and 24 days is January 5.
        for _ in 0..<2 {
            need(app.staticTexts["Period in 12 days"], 30)
            need(text(app, "about January 5"))
            reopen(app, today: "2026-12-24")
        }

        app = open("-fresh", "-today", "2026-12-24")
        setUpTo(app, ends: false)
        setLength(app, taps: 6, longer: true, says: "34 days")
        app.buttons["I’m not sure"].tap()
        need(app.buttons["Show my cycle"])
        app.buttons["Show my cycle"].tap()
        for _ in 0..<2 {
            need(app.staticTexts["Day 13 of your period"], 30)
            need(text(app, "Day 13 of a cycle of about 28 days"))
            need(app.buttons["My period ended"])
            reopen(app, today: "2026-12-24")
        }
    }

    func testEverySettingIsKept() {
        let app = open("-demo", "one", "-reminder", "-unlock", "-today", "2026-12-24")
        openSettings(app)
        flip(toggle(app, "Show fertile window"))
        let more = app.steppers.firstMatch.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Increment' OR identifier CONTAINS[c] 'Increment'")).firstMatch
        need(more)
        for _ in 0..<3 { more.tap() }
        need(text(app, "31 days"))
        let before = app.buttons.matching(NSPredicate(format: "label CONTAINS '2 days before' OR value CONTAINS '2 days before'")).firstMatch
        reach(app, before)
        before.tap()
        need(app.buttons["5 days before"])
        app.buttons["5 days before"].tap()
        sleep(1)
        app.datePickers.firstMatch.tap()
        let hour = app.pickerWheels.element(boundBy: 0)
        need(hour)
        hour.adjust(toPickerWheelValue: "7")
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "20")
        picture("82-time")
        // Beside the wheels, so only they close.
        let aside = app.buttons["PopoverDismissRegion"].firstMatch
        aside.exists ? aside.tap() : app.staticTexts["Settings"].tap()
        sleep(1)
        for _ in 0..<3 { app.swipeDown() }
        flip(toggle(app, "Lock with"))
        sleep(2)
        XCTAssertEqual(toggle(app, "Lock with").value as? String, "1")
        picture("82-settings-changed")

        reopen(app, today: "2026-12-24", "-stay-locked")
        need(app.staticTexts["Locked"], 30)
        reopen(app, today: "2026-12-24", "-unlock")
        // December 12 and 31 days is January 12.
        need(text(app, "about January 12"), 30)
        XCTAssertFalse(text(app, "Fertile").exists)
        openSettings(app)
        picture("82-settings-reopened")
        XCTAssertEqual(toggle(app, "Lock with").value as? String, "1")
        XCTAssertEqual(toggle(app, "Show fertile window").value as? String, "0")
        XCTAssertEqual(toggle(app, "Reminder").value as? String, "1")
        need(text(app, "31 days"))
        need(app.buttons.matching(NSPredicate(format: "label CONTAINS '5 days before' OR value CONTAINS '5 days before'")).firstMatch)
        let time = app.datePickers.firstMatch
        XCTAssertTrue(time.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '7:20' OR value CONTAINS '7:20'")).firstMatch.exists, time.debugDescription)
        flip(toggle(app, "Reminder"))
        flip(toggle(app, "Lock with"))
        sleep(2)
        flip(toggle(app, "Show fertile window"))
        sleep(1)
        reopen(app, today: "2026-12-24", "-stay-locked")
        openSettings(app)
        XCTAssertEqual(toggle(app, "Lock with").value as? String, "0")
        XCTAssertEqual(toggle(app, "Show fertile window").value as? String, "1")
        XCTAssertEqual(toggle(app, "Reminder").value as? String, "0")
        XCTAssertFalse(text(app, "days before").exists)
    }

    func testTheFlowerColorIsKept() {
        let app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        func openColors() {
            openSettings(app)
            let door = row(app, "New each month")
            reach(app, door)
            door.tap()
            need(app.staticTexts["Newest"])
        }
        openColors()
        XCTAssertTrue(color(app, "Cyclamen").isSelected)
        color(app, "Iris").tap()
        reopen(app, today: "2026-12-24")
        openColors()
        XCTAssertTrue(color(app, "Iris").isSelected)
        XCTAssertFalse(color(app, "Cyclamen").isSelected)
        color(app, "Cyclamen").tap()
        reopen(app, today: "2026-12-24")
        openColors()
        XCTAssertTrue(color(app, "Cyclamen").isSelected)
    }

    func testChangedAddedAndDeletedPeriodsAreKept() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        openCalendar(app)
        // Not over after all.
        app.buttons["Saturday, December 12"].tap()
        need(app.buttons["Save changes"])
        front(app, "It hasn’t ended yet").tap()
        app.buttons["Save changes"].tap()
        need(app.buttons["Saturday, December 19"])
        sleep(1)
        XCTAssertEqual(app.buttons["Saturday, December 19"].value as? String, "Period")
        reopen(app, today: "2026-12-24")
        need(app.staticTexts["Day 13 of your period"], 30)
        app.buttons["My period ended"].tap()
        need(app.staticTexts["Saved. 13 days."])
        app.buttons["Done"].tap()
        reopen(app, today: "2026-12-24")
        openCalendar(app)
        XCTAssertEqual(app.buttons["Wednesday, December 23"].value as? String, "Period")

        // Gone, and it stays gone.
        app.buttons["Saturday, December 12"].tap()
        need(app.buttons["Delete this period"])
        app.buttons["Delete this period"].tap()
        need(app.alerts.buttons["Delete"])
        app.alerts.buttons["Delete"].tap()
        sleep(1)
        reopen(app, today: "2026-12-24")
        openCalendar(app)
        XCTAssertNotEqual(app.buttons["Saturday, December 12"].value as? String, "Period")

        // Added again from the calendar, two days shorter.
        app.buttons["Saturday, December 12"].tap()
        need(app.buttons["Cancel"])
        front(app, "Monday, December 14").tap()
        app.buttons["Save"].tap()
        need(app.staticTexts["1 period added."])
        app.buttons["Done"].tap()
        reopen(app, today: "2026-12-24")
        openCalendar(app)
        for (day, value) in [("Friday, December 11", ""), ("Saturday, December 12", "Period"), ("Monday, December 14", "Period"), ("Tuesday, December 15", "")] {
            XCTAssertEqual(app.buttons[day].value as? String ?? "", value, day)
        }
    }

    /// Picks a day in Apple's own small calendar, which opens from a date field.
    private func pick(_ app: XCUIApplication, field: Int, _ day: String, _ number: String, line: UInt = #line) {
        let date = app.datePickers.element(boundBy: field)
        need(date, line: line)
        // Its middle is the date itself, however wide the field is.
        (date.buttons.firstMatch.exists ? date.buttons.firstMatch : date).tap()
        sleep(1)
        let months = app.collectionViews
        need(months.firstMatch, line: line)
        let named = months.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", day)).firstMatch
        let target = named.exists ? named : months.staticTexts[number].firstMatch
        if !target.exists { picture("82-date-picker"); XCTFail(app.debugDescription, line: line) }
        target.tap()
        sleep(1)
        let aside = app.buttons["PopoverDismissRegion"].firstMatch
        if aside.exists { aside.tap() }
        sleep(1)
    }

    /// The first day alone, the last day alone, and both at once. Each time the app is closed and opened again.
    func testMovedFirstAndLastDaysAreKept() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        var first = 12, last = 16
        for (newFirst, newLast) in [(10, 16), (10, 18), (13, 15)] {
            openCalendar(app)
            app.buttons["Sunday, December 13"].tap()
            need(app.staticTexts["Dec \(first) to \(last)"])
            let names = [10: "Thursday, December 10", 13: "Sunday, December 13", 15: "Tuesday, December 15", 18: "Friday, December 18"]
            if newFirst != first { pick(app, field: 0, names[newFirst]!, "\(newFirst)") }
            if newLast != last { pick(app, field: 1, names[newLast]!, "\(newLast)") }
            need(app.staticTexts["Dec \(newFirst) to \(newLast)"])
            need(app.staticTexts["\(newLast - newFirst + 1) days"])
            picture("82-moved-\(newFirst)-\(newLast)")
            app.buttons["Save changes"].tap()
            sleep(1)
            (first, last) = (newFirst, newLast)
            reopen(app, today: "2026-12-24")
            openCalendar(app)
            let logged = app.buttons.matching(NSPredicate(format: "value == 'Period' AND label CONTAINS ' December '")).allElementsBoundByIndex.compactMap { Int($0.label.split(separator: " ").last ?? "") }
            XCTAssertEqual(Set(logged), Set(first...last))
            app.buttons["Today"].tap()
            need(text(app, "Day \(24 - first + 1) of a cycle"))
        }
    }

    /// "Other", for a period that started earlier than yesterday.
    func testAnEarlierStartIsKept() {
        let app = open("-demo", "five", "-today", "2027-01-14")
        need(app.buttons["My period started"], 30)
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        row(app, "Other").tap()
        pick(app, field: 0, "Saturday, January 9", "9")
        app.buttons["Save start date"].tap()
        for _ in 0..<2 {
            need(app.staticTexts["Day 6 of your period"], 30)
            need(app.staticTexts["Started Saturday, January 9"])
            reopen(app, today: "2027-01-14")
        }
    }

    func testALoggedStartIsKept() {
        for (chip, day, start) in [("Today", "Day 1 of your period", "Saturday, January 9, today"), ("Friday", "Day 2 of your period", "Friday, January 8")] {
            let app = open("-demo", "five", "-today", "2027-01-09")
            need(app.buttons["My period started"], 30)
            app.buttons["My period started"].tap()
            need(app.buttons["Save start date"])
            // "Today" is a tab too, and the tab lies behind the sheet.
            if chip != "Today" { row(app, chip).tap() }
            app.buttons["Save start date"].tap()
            for _ in 0..<2 {
                need(app.staticTexts[day], 30)
                app.buttons["Calendar"].tap()
                need(app.buttons[start])
                XCTAssertEqual(app.buttons[start].value as? String, "Period")
                reopen(app, today: "2027-01-09")
            }
        }
    }

    func testFlowAndSymptomsAreKept() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        openCalendar(app)
        app.buttons["Sunday, December 13"].tap()
        need(app.buttons["Flow and symptoms, Dec 13"])
        app.buttons["Flow and symptoms, Dec 13"].tap()
        let chosen: Set = ["Heavy", "Cramps", "Low mood"]
        need(app.buttons["Heavy"])
        for name in chosen { app.buttons[name].tap() }
        app.buttons["Save"].tap()
        for _ in 0..<2 {
            reopen(app, today: "2026-12-24")
            openCalendar(app)
            XCTAssertEqual(app.buttons["Sunday, December 13"].value as? String, "Period, Has a note")
            app.buttons["Sunday, December 13"].tap()
            app.buttons["Flow and symptoms, Dec 13"].tap()
            need(app.buttons["Heavy"])
            for name in ["Light", "Medium", "Heavy", "Cramps", "Headache", "Backache", "Bloating", "Tired", "Low mood"] {
                XCTAssertEqual(app.buttons[name].isSelected, chosen.contains(name), name)
            }
        }
    }

    /// What someone waves away stays away.
    func testAnsweredSuggestionsStayAway() {
        for (demo, question, answer) in [("five", "Keep a spare copy", "Not now"), ("one", "Add older periods", "Not now"), ("gap", "Was a period missed?", "Nothing was missed")] {
            let app = open("-demo", demo, "-today", "2026-12-24")
            openCalendar(app)
            let title = app.staticTexts[question].firstMatch, button = app.buttons[answer].firstMatch
            reach(app, button, above: app.buttons["Today"], clear: 56)
            need(title)
            button.tap()
            sleep(1)
            XCTAssertFalse(title.exists, question)
            reopen(app, today: "2026-12-24")
            openCalendar(app)
            sleep(1)
            app.swipeUp()
            XCTAssertFalse(title.exists, "\(question) comes back")
        }
    }
}
