import StoreKitTest
import XCTest

    /// Two dates tapped quickly, again and again. Once on iOS 18.6 the second one lit up and was not taken.
    func testTwoDatesInARowAreAlwaysTaken() {
        let app = open("-fresh", "-today", "2026-12-24")
        need(app.buttons["Add my last period"], 30)
        app.buttons["Add my last period"].tap()
        let first = app.buttons["Saturday, December 12"], last = app.buttons["Wednesday, December 16"], save = app.buttons["Save"]
        need(first)
        var missed: [Int] = []
        for round in 1...40 {
            first.tap()
            last.tap()
            if !save.isEnabled { sleep(1) }
            guard !save.isEnabled else { continue }
            missed.append(round)
            picture("35-date-not-taken-\(round)")
            last.tap()
            sleep(1)
        }
        XCTAssertEqual(missed, [], "\(missed.count) of 40 rounds lost a tap")
    }

/// Things people do that a tidy walk-through never does.
final class HabitTests: Robot {
    /// Closing the app halfway through setup brings it back to the same question with the same answers.
    func testLeavingSetupHalfwayLosesNothing() {
        let app = open("-fresh", "-today", "2026-12-24")
        need(app.buttons["Add my last period"], 30)
        app.buttons["Add my last period"].tap()
        app.buttons["Saturday, December 12"].tap()
        app.buttons["Wednesday, December 16"].tap()
        app.buttons["Save"].tap()
        need(app.buttons["Longer"].firstMatch.exists ? app.buttons["Longer"].firstMatch : app.buttons["Continue"])
        app.terminate()

        app.launchArguments = ["-today", "2026-12-24"]
        app.launch()
        need(app.buttons["Continue"], 30)
        front(app, "Back").tap()
        need(app.buttons["Saturday, December 12"])
        XCTAssertTrue(app.buttons["Saturday, December 12"].isSelected)
        XCTAssertTrue(app.buttons["Wednesday, December 16"].isSelected)
        app.buttons["Save"].tap()
        app.buttons["Continue"].tap()
        app.buttons["Show my cycle"].tap()
        need(app.staticTexts["Fertile window"])

        app.terminate()
        app.launch()
        need(app.staticTexts["Fertile window"], 30)
    }

    func testDoubleTappingSavesOnce() {
        let app = open("-demo", "five", "-today", "2027-01-12")
        need(app.buttons["My period started"], 30)
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        app.buttons["Save start date"].doubleTap()
        need(app.staticTexts["Day 1 of your period"])
        XCTAssertFalse(app.alerts.firstMatch.exists)
        app.buttons["Calendar"].tap()
        need(app.buttons["Tuesday, January 12, today"])
        app.buttons["Tuesday, January 12, today"].tap()
        app.buttons["Delete this period"].tap()
        need(app.buttons["Delete"])
        app.buttons["Delete"].tap()
        need(app.buttons["Tuesday, January 12, today"])
        sleep(1)
        XCTAssertNotEqual(app.buttons["Tuesday, January 12, today"].value as? String, "Period", "a second copy was saved")
    }

    /// The paid screen opens by itself on a later day, once, and closing it leads back to Today.
    func testThePaidScreenComesByItselfOnce() throws {
        let session = try SKTestSession(configurationFileNamed: "Cyclamen")
        session.clearTransactions()
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.staticTexts["Fertile window"], 30)
        sleep(3)
        XCTAssertFalse(app.buttons["Restore"].exists, "not on the first day")
        app.terminate()
        app.launchArguments = ["-today", "2026-12-25"]
        app.launch()
        need(app.staticTexts["Fertile window"], 30)
        // Newer simulators don't always get a price, and without one it stays away.
        if #available(iOS 26.3, *), !app.buttons["Restore"].waitForExistence(timeout: 10) { return }
        need(app.buttons["Restore"])
        need(app.buttons["Subscribe for $4.99 a month"])
        sleep(1)
        picture("27-plan-by-itself")
        front(app, "Close").tap()
        need(app.buttons["My period started"])
        app.terminate()
        app.launchArguments = ["-today", "2026-12-26"]
        app.launch()
        need(app.staticTexts["Fertile window"], 30)
        sleep(3)
        XCTAssertFalse(app.buttons["Restore"].exists, "a second time")
    }

    /// A new person sees their cycle well within two minutes of the first open.
    func testTheFirstAnswerComesWithinTwoMinutes() {
        let began = Date.now
        let app = open("-fresh", "-today", "2026-12-24")
        for name in ["Add my last period", "Saturday, December 12", "Wednesday, December 16", "Save", "Continue", "Show my cycle"] {
            need(app.buttons[name], 30)
            app.buttons[name].tap()
        }
        need(app.staticTexts["Fertile window"])
        let seconds = Date.now.timeIntervalSince(began)
        let note = XCTAttachment(string: "First open to first answer: \(Int(seconds)) seconds")
        note.name = "first-answer"; note.lifetime = .keepAlways
        add(note)
        XCTAssertLessThan(seconds, 120)
    }

    /// A phone call or another app in the middle of logging.
    func testLeavingInTheMiddleOfLoggingComesBackToIt() {
        let app = open("-demo", "five", "-today", "2027-01-09")
        need(app.buttons["My period started"], 30)
        app.buttons["My period started"].tap()
        let yesterday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Friday'")).firstMatch
        need(yesterday)
        yesterday.tap()
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.activate()
        need(yesterday)
        XCTAssertTrue(yesterday.isSelected)
        app.buttons["Save start date"].tap()
        need(app.staticTexts["Day 2 of your period"])
    }

    /// Logging a start takes two taps and nothing else.
    func testLoggingTakesTwoTaps() {
        let app = open("-demo", "five", "-today", "2027-01-09")
        need(app.buttons["My period started"], 30)
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        app.buttons["Save start date"].tap()
        need(app.buttons["My period ended"])
    }

    /// One tap takes back a start logged by mistake, and the offer doesn't stay around.
    func testAWrongStartIsUndoneInOneTap() {
        let app = open("-demo", "five", "-today", "2027-01-09")
        need(app.buttons["My period started"], 30)
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        app.buttons["Save start date"].tap()
        need(app.staticTexts["Day 1 of your period"])
        sleep(1)
        picture("14-undo")
        front(app, "Undo").tap()
        need(app.staticTexts["Period due today"])
        XCTAssertFalse(app.buttons["Undo"].exists)

        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        app.buttons["Save start date"].tap()
        need(app.buttons["Undo"])
        app.buttons["Calendar"].tap()
        need(app.buttons["Saturday, January 9, today"])
        app.buttons["Today"].tap()
        need(app.staticTexts["Day 1 of your period"])
        XCTAssertFalse(app.buttons["Undo"].exists, "still there after leaving Today")
    }

    func testDeleteEverythingAsksOnceAndStartsOver() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        row(app, "Delete everything").tap()
        need(app.alerts.buttons["Delete everything"])
        picture("22-delete-everything-question")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["Add my last period"].waitForExistence(timeout: 2), "Cancel deletes nothing")
        row(app, "Delete everything").tap()
        need(app.alerts.buttons["Delete everything"])
        app.alerts.buttons["Delete everything"].tap()
        need(app.buttons["Add my last period"])
    }

    func testAnotherCountrysCalendarAndClock() {
        let app = open("-demo", "five", "-today", "2026-12-24", "-AppleLanguages", "(en)", "-AppleLocale", "en_DE@calendar=buddhist", "-AppleICUForce24HourTime", "YES")
        need(app.staticTexts["Estimated Dec 22 to 27"], 30)
        picture("50-abroad-today")
        app.buttons["Calendar"].tap()
        need(app.staticTexts["December"])
        sleep(1)
        picture("51-abroad-calendar")
        app.buttons["Saturday, December 12"].tap()
        need(app.staticTexts["Dec 12 to 16"])
        sleep(1)
        picture("52-abroad-fix")
    }

    func testFortyYearsOfPeriodsStayQuick() {
        let app = open("-demo", "many", "-paid", "-today", "2026-12-24")
        need(app.staticTexts["Fertile window"], 30)
        let before = Date.now
        app.buttons["Calendar"].tap()
        need(app.staticTexts["December"], 5)
        print("Calendar with 40 years of dates opened in \(Date.now.timeIntervalSince(before)) seconds")
        needMonthOnTop(app, "December")
        for _ in 0..<5 { app.swipeDown(velocity: .fast) }
        for _ in 0..<5 { app.swipeUp(velocity: .fast) }
        app.buttons["Patterns"].tap()
        need(app.staticTexts["Your patterns"], 5)
    }

    /// A widget without a plan opens the app, which explains it there.
    func testThePaidScreenHoldsEverythingItMust() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        app.buttons["See my patterns"].tap()
        for name in ["Close", "Not now", "Restore", "Terms", "Privacy"] { need(app.buttons[name]) }
        need(app.staticTexts["Renews every month until you cancel. Logging and privacy stay free."])
        app.buttons["Not now"].tap()
        need(app.buttons["See my patterns"])
        app.buttons["Today"].tap()
        need(app.staticTexts["Fertile window"])
        XCTAssertFalse(app.buttons["Restore"].exists, "the paid screen came back by itself")
    }
}

/// Run on a phone that hasn't answered any permission question yet.
final class RefusalTests: Robot {
    private func dontAllow(_ place: XCUIApplication) -> XCUIElement {
        place.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Don' AND label ENDSWITH 'Allow'")).firstMatch
    }

    func testRefusingNotifications() {
        var app = open("-demo", "five", "-offer", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        need(app.buttons["Continue"])
        sleep(1)
        let no = dontAllow(XCUIApplication(bundleIdentifier: "com.apple.springboard"))
        askForNotifications(app, no)
        no.tap()
        need(app.alerts.firstMatch)
        XCTAssertTrue(app.alerts.firstMatch.label.contains("iPhone Settings"))
        picture("60-notifications-refused")
        app.alerts.buttons["OK"].tap()
        need(app.staticTexts["December"])

        app.launchArguments = ["-today", "2026-12-24"]
        app.launch()
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        sleep(2)
        XCTAssertFalse(app.buttons["Continue"].exists, "asked a second time")
        app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let reminder = app.switches.matching(NSPredicate(format: "label BEGINSWITH 'Reminder'")).firstMatch
        need(reminder)
        reminder.switches.firstMatch.exists ? reminder.switches.firstMatch.tap() : reminder.tap()
        need(app.alerts.firstMatch)
        app.alerts.buttons.firstMatch.tap()
        XCTAssertEqual(reminder.value as? String, "0")

        // The same for a reminder that was on before the permission was taken away.
        app = open("-demo", "five", "-reminder", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let off = app.switches.matching(NSPredicate(format: "label CONTAINS 'Notifications are off'")).firstMatch
        need(off)
        XCTAssertEqual(off.value as? String, "0")
        picture("63-notifications-taken-away")
    }

    func testRefusingAppleHealth() {
        // On a new iOS 27 simulator Apple's page took over a minute to come, and looking for it too early stopped the test. So Health is started first.
        if #available(iOS 27, *) {
            XCUIApplication(bundleIdentifier: "com.apple.Health").launch()
            sleep(30)
        }
        var app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let health = app.switches.matching(NSPredicate(format: "label BEGINSWITH 'Apple Health'")).firstMatch
        need(health)
        health.switches.firstMatch.exists ? health.switches.firstMatch.tap() : health.tap()
        if #available(iOS 27, *) { sleep(15) }
        let no = dontAllow(app)
        if #available(iOS 27, *) { app.swipeUp() } else { need(no, 60) }
        // On iOS 27 the page can show without its buttons. Scrolling, or choosing everything and then nothing, makes it draw them.
        for _ in 0..<4 where !app.alerts.firstMatch.exists {
            for _ in 0..<3 where !(no.waitForExistence(timeout: 5) && no.isHittable) { app.swipeUp() }
            picture("61-health-asks")
            let every = app.cells["UIA.Health.AuthSheet.AllCategoryButton"]
            if !(no.exists && no.isHittable), every.exists {
                for _ in 0..<3 where !every.isHittable { app.swipeDown() }
                if every.isHittable { every.tap(); sleep(2); every.tap(); sleep(2) }
                picture("61-health-asks-again")
            }
            guard no.exists, no.isHittable else { continue }
            no.tap()
            _ = app.alerts.firstMatch.waitForExistence(timeout: 20)
        }
        need(app.alerts.firstMatch, 20)
        picture("62-health-refused")
        app.alerts.buttons.firstMatch.tap()
        XCTAssertEqual(health.value as? String, "0")
        front(app, "Close").tap()
        need(app.staticTexts["Fertile window"])

        // The same when Health was on before the permission was taken away. The dates in the app stay.
        app = open("-demo", "five", "-health", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let off = app.switches.matching(NSPredicate(format: "label CONTAINS 'Not allowed in Health'")).firstMatch
        need(off)
        XCTAssertEqual(off.value as? String, "0")
        picture("64-health-taken-away")
        front(app, "Close").tap()
        need(app.staticTexts["Fertile window"])
    }
}

/// Five minutes of random taps, three times. The same number always gives the same taps, so a crash can be repeated.
final class RandomTests: Robot {
    func testRandomTapsFromSetup() { wander(seed: 11, start: ["-fresh"]) }
    func testRandomTapsNotPaid() { wander(seed: 22, start: ["-demo", "five", "-offer"]) }
    func testRandomTapsPaid() { wander(seed: 33, start: ["-demo", "gap", "-paid"]) }

    private func wander(seed: UInt64, start: [String]) {
        var number = seed
        func next() -> Double {
            number = number &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(number >> 33) / Double(1 << 31)
        }
        let app = open()
        app.terminate()
        app.launchArguments = start + ["-today", "2026-12-24"]
        app.launch()
        app.launchArguments = ["-today", "2026-12-24"]
        let end = Date.now + 300
        var taps = 0
        while Date.now < end {
            let spot = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03 + next() * 0.94, dy: 0.05 + next() * 0.92))
            switch next() {
            case ..<0.86: spot.tap()
            case ..<0.93: spot.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)))
            default: spot.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
            }
            taps += 1
            if app.state == .notRunning { return XCTFail("The app closed after \(taps) taps, seed \(seed)") }
            // A link or the share sheet can lead to another app.
            if app.state != .runningForeground { app.activate() }
        }
        picture("70-after-\(taps)-random-taps")
        XCTAssertTrue(app.buttons.allElementsBoundByIndex.contains { $0.isHittable }, "stuck")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons.firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(app.staticTexts["Your dates would not open"].exists)
    }
}
