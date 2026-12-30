import StoreKitTest
import XCTest

/// Walks through every step the way a person would, and takes a picture of each.
final class TourTests: Robot {
    func testSetupReminderAndCalendar() {
        let app = open("-fresh", "-today", "2026-12-24")
        need(app.buttons["Add my last period"], 30)
        picture("01-first-open")
        app.buttons["Add my last period"].tap()
        need(app.buttons["Saturday, December 12"])
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Saturday, December 12"].tap()
        app.buttons["Wednesday, December 16"].tap()
        sleep(1)
        picture("02-last-period")
        app.buttons["Save"].tap()
        need(app.buttons["Continue"])
        picture("03-usual-length")
        app.buttons["Continue"].tap()
        need(app.buttons["Show my cycle"])
        picture("04-fertile-window")
        app.buttons["Show my cycle"].tap()
        need(app.staticTexts["Fertile window"])
        XCTAssertTrue(app.staticTexts["Estimated Dec 22 to 27"].exists)
        XCTAssertTrue(app.staticTexts["An estimate, not birth control."].exists)
        picture("05-today")

        app.buttons["Calendar"].tap()
        need(app.staticTexts["Want a heads-up?"])
        sleep(1)
        picture("06-reminder-offer")
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        askForNotifications(app, allow)
        picture("07-iphone-asks")
        allow.tap()
        need(app.staticTexts["December"])
        sleep(1)
        picture("08-calendar-first-month")
        app.swipeUp()
        picture("08-calendar-older-card")
        front(app, "Add older periods").tap()
        need(row(app, "Tap them in"))
        sleep(1)
        picture("09-add-older")
        row(app, "Tap them in").tap()
        need(app.buttons["Saturday, November 14"])
        app.buttons["Saturday, November 14"].tap()
        app.buttons["Wednesday, November 18"].tap()
        sleep(1)
        picture("09-tap-them-in")
        app.buttons["Save"].tap()
        need(app.staticTexts["1 period added."])
        app.buttons["Done"].tap()
    }

    func testCalendarAndFixingAPeriod() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        let day = app.buttons["Saturday, December 12"]
        needMonthOnTop(app, "December")
        picture("08-calendar")
        XCTAssertTrue(day.isHittable, "the calendar opens on this month")
        XCTAssertEqual(day.value as? String, "Period")
        day.tap()
        need(app.staticTexts["Dec 12 to 16"])
        sleep(1)
        picture("10-fix-a-period")
        app.buttons["Delete this period"].tap()
        need(app.alerts.buttons["Delete"])
        picture("10-delete-question")
        app.alerts.buttons["Cancel"].tap()
        need(app.staticTexts["Dec 12 to 16"])
        app.buttons["Delete this period"].tap()
        need(app.alerts.buttons["Delete"])
        app.alerts.buttons["Delete"].tap()
        need(day)
        sleep(1)
        XCTAssertNotEqual(day.value as? String, "Period")
    }

    private func everyButton(in element: XCUIElementSnapshot) -> [XCUIElementSnapshot] {
        (element.elementType == .button ? [element] : []) + element.children.flatMap(everyButton)
    }

    /// Scrolls the calendar bit by bit. The round buttons used to lie on top of the card and the days.
    func testNothingLiesOnTopInTheCalendar() throws {
        for (demo, card) in [("five", "Save a copy"), ("gap", "Add it"), ("one", "Add older periods")] {
            let app = open("-demo", demo, "-today", "2026-12-24")
            need(app.buttons["Calendar"], 30)
            app.buttons["Calendar"].tap()
            needMonthOnTop(app, "December")
            var seen = false
            for _ in 0..<8 {
                let below = app.buttons["Today"].frame.minY
                // One look at the whole screen. Asking for every button by itself took over seven minutes on a slow Mac.
                let buttons = everyButton(in: try app.snapshot()).filter { $0.frame.maxY < below && $0.frame.minY > 0 }.map { ($0.label, $0.frame.insetBy(dx: 1, dy: 1)) }
                seen = seen || buttons.contains { $0.0 == card && $0.1.width > 100 }
                for round in buttons where round.0 == "Add older periods" && round.1.width < 60 {
                    for other in buttons where other.1 != round.1 { XCTAssertFalse(round.1.intersects(other.1), "\(round.0) lies on \(other.0)") }
                }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.48)))
            }
            XCTAssertTrue(seen, "the card with \(card)")
        }
    }

    func testDueLateAndLogging() {
        var app = open("-demo", "five", "-today", "2027-01-09")
        need(app.staticTexts["Period due today"], 30)
        picture("11-period-due")
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        sleep(1)
        picture("13-log-the-start")
        app.buttons["Save start date"].tap()
        need(app.staticTexts["Day 1 of your period"])

        app = open("-demo", "five", "-today", "2027-01-12")
        need(app.staticTexts["3 days late"], 30)
        picture("12-late")

        app = open("-demo", "open", "-today", "2027-01-11")
        need(app.staticTexts["Day 3 of your period"], 30)
        picture("14-during")

        app = open("-demo", "open", "-today", "2027-01-13")
        need(app.buttons["My period ended"], 30)
        app.buttons["My period ended"].tap()
        need(app.staticTexts["Saved. 5 days."])
        sleep(1)
        picture("15-log-the-end")
        app.buttons.matching(identifier: "Change dates").allElementsBoundByIndex.first { $0.isHittable }?.tap()
        need(app.buttons["Save changes"])
    }

    /// iOS 27 still hands over a purchase that a parent refused. It must not start the plan, now or at the next opening.
    func testAParentSaysNo() throws {
        let session = try SKTestSession(configurationFileNamed: "Cyclamen")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        session.askToBuyEnabled = true
        defer { session.askToBuyEnabled = false; session.clearTransactions() }
        var app = open("-demo", "five", "-today", "2026-12-24")
        let ahead = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Look ahead'")).firstMatch
        func reachLookAhead() {
            need(app.buttons["Calendar"], 30)
            app.buttons["Calendar"].tap()
            need(app.staticTexts["December"])
            for _ in 0..<6 where !(ahead.exists && ahead.isHittable && ahead.frame.maxY < app.buttons["Today"].frame.minY - 40) { app.swipeUp() }
            need(ahead)
        }
        reachLookAhead()
        ahead.tap()
        let pay = app.buttons["Subscribe for $4.99 a month"]
        if #available(iOS 26.3, *), !pay.waitForExistence(timeout: 30) { throw XCTSkip("This simulator's App Store doesn't answer") }
        need(pay, 20)
        pay.tap()
        need(app.alerts.firstMatch, 60)
        picture("17-waiting-for-a-parent")
        app.alerts.buttons.firstMatch.tap()
        try session.declineAskToBuyTransaction(identifier: XCTUnwrap(session.allTransactions().last).identifier)
        sleep(10)
        XCTAssertFalse(app.staticTexts["2027"].exists, "a refused purchase opened the year")
        need(pay)

        app = open("-demo", "five", "-today", "2026-12-24")
        sleep(10)
        reachLookAhead()
        XCTAssertFalse(app.buttons["Next 12 months"].exists, "a refused purchase started the plan at the next opening")
        picture("17-after-a-parent-said-no")
    }

    func testLookingAheadAndPaying() throws {
        let session = try SKTestSession(configurationFileNamed: "Cyclamen")
        session.disableDialogs = true
        session.clearTransactions()
        var app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        need(app.staticTexts["December"])
        let ahead = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Look ahead'")).firstMatch
        for _ in 0..<6 where !(ahead.exists && ahead.isHittable && ahead.frame.maxY < app.buttons["Today"].frame.minY - 40) { app.swipeUp() }
        sleep(1)
        picture("16-look-further-ahead")
        ahead.tap()
        let pay = app.buttons["Subscribe for $4.99 a month"]
        if #available(iOS 26.3, *), !pay.waitForExistence(timeout: 30) {
            // The App Store of newer simulators doesn't always answer. Then this shows what people see offline.
            need(app.buttons["Can’t reach the App Store. Try again"])
            picture("17-paid-screen-offline")
        } else {
            need(pay, 20)
            need(app.descendants(matching: .any)["$4.99 a month"].firstMatch)
            sleep(1)
            picture("17-paid-screen")
            pay.tap()
            // On iOS 18 the simulator's App Store can report the payment late. The app opens the year whenever it arrives.
            need(app.staticTexts["2027"], 90)
            front(app, "Close").tap()
        }

        app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        need(app.buttons["Next 12 months"])
        app.buttons["Next 12 months"].tap()
        need(app.staticTexts["2027"])
        sleep(1)
        picture("18-year-ahead")
        front(app, "Close").tap()
        app.buttons["Patterns"].tap()
        need(app.staticTexts["Your patterns"])
        sleep(1)
        picture("19-patterns")
        app.buttons["All 5 cycle reports"].tap()
        need(app.staticTexts["Cycle reports"])
        sleep(1)
        picture("19-cycle-reports")
        front(app, "Close").tap()
        for _ in 0..<3 where !app.buttons["Page for my doctor"].isHittable { app.swipeUp() }
        picture("19-patterns-lower")
        tapAboveTabs(app, "Page for my doctor")
        need(app.staticTexts["For your doctor"])
        need(app.buttons["Share or print"])
        sleep(1)
        picture("20-doctor-page")
        session.clearTransactions()
    }

    func testPlanningAroundIt() {
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        let open = row(app, "Plan around it")
        need(open)
        for _ in 0..<3 where !open.isHittable { app.swipeUp() }
        sleep(1)
        picture("27-calendar-with-plan-around")
        open.tap()
        need(app.buttons["Month after"])
        app.buttons["Month after"].tap()
        front(app, "Saturday, January 9").tap()
        front(app, "Tuesday, January 12").tap()
        need(app.staticTexts["Your period is likely then"])
        need(app.staticTexts["Nearest dates that look clear"])
        sleep(1)
        picture("28-plan-around-it")
        // For the App Store: a little further down, so the line about birth control is clear of the Home bar.
        let note = app.staticTexts["An estimate, not birth control."].firstMatch
        for _ in 0..<5 where note.exists && note.frame.maxY > app.frame.maxY - 50 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.67)), withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        sleep(1)
        picture("28-plan-around-it-whole")
        // Taking a suggestion has to give a clear answer.
        let other = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "(Dec|Jan) \\d+ to .*")).firstMatch
        for _ in 0..<3 where !other.isHittable { app.swipeUp() }
        other.tap()
        need(app.staticTexts["Looks clear"])
        sleep(1)
        picture("28-plan-around-it-clear")
        front(app, "Close").tap()
        need(app.staticTexts["December"])
    }

    /// Free, optional, and there again the next time.
    func testHowWasToday() {
        var app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["How was today?"], 30)
        picture("29-today-with-button")
        app.buttons["How was today?"].tap()
        need(app.buttons["Headache"])
        XCTAssertFalse(app.buttons["Heavy"].exists, "flow is only asked during a period")
        app.buttons["Headache"].tap()
        XCTAssertTrue(app.buttons["Headache"].isSelected)
        sleep(1)
        picture("29-how-was-today")
        app.buttons["Save"].tap()
        need(app.buttons["Settings"])
        app.terminate()
        app.launchArguments = ["-today", "2026-12-24"]
        app.launch()
        need(app.buttons["How was today?"], 30)
        XCTAssertEqual(app.buttons["How was today?"].value as? String, "Saved")
        app.buttons["How was today?"].tap()
        need(app.buttons["Headache"])
        XCTAssertTrue(app.buttons["Headache"].isSelected)
        app.buttons["Cancel"].tap()

        app = open("-demo", "five", "-notes", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        let day = app.buttons["Sunday, December 13"]
        needMonthOnTop(app, "December")
        picture("30-calendar-with-notes")
        XCTAssertEqual(day.value as? String, "Period, Has a note")
        day.tap()
        need(app.buttons["Flow and symptoms, Dec 13"])
        sleep(1)
        picture("30-a-period-day")
        app.buttons["Flow and symptoms, Dec 13"].tap()
        need(app.buttons["Heavy"])
        XCTAssertTrue(app.buttons["Heavy"].isSelected)
        sleep(1)
        picture("30-flow-and-symptoms")
        app.buttons["Cancel"].tap()
        app.buttons["Saturday, December 19"].tap()
        need(app.buttons["Symptoms, Dec 19"])
        sleep(1)
        picture("30-any-other-day")
    }

    /// Opened twice, from both places, with no plan.
    func testTheDoctorPageIsFree() {
        let app = open("-demo", "five", "-notes", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.buttons["See my patterns"])
        for _ in 0..<3 where !app.buttons["Page for my doctor"].isHittable { app.swipeUp() }
        sleep(1)
        picture("20-doctor-page-offer")
        tapAboveTabs(app, "Page for my doctor")
        need(app.buttons["Share or print"])
        sleep(1)
        picture("20-doctor-page-with-notes")
        front(app, "Close").tap()
        app.buttons["Today"].tap()
        app.buttons["Settings"].tap()
        let page = row(app, "Page for my doctor")
        need(page)
        for _ in 0..<3 where !page.isHittable { app.swipeUp() }
        page.tap()
        need(app.buttons["Share or print"])
        XCTAssertFalse(app.buttons["Restore"].exists)
    }

    func testNewEachMonth() {
        var app = open("-demo", "five", "-paid", "-today", "2027-02-01")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        app.swipeUp()
        need(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Renews '")).firstMatch)
        picture("22-settings-with-plan")
        row(app, "New each month").tap()
        need(app.staticTexts["Newest"])
        sleep(1)
        picture("25-new-each-month")
        row(app, "Iris").tap()
        XCTAssertTrue(row(app, "Iris").isSelected)
        front(app, "Close").tap()
        front(app, "Close").tap()
        need(app.buttons["Patterns"])
        picture("26-today-in-iris")

        app = open("-demo", "five", "-today", "2027-02-01")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        app.swipeUp()
        sleep(1)
        row(app, "New each month").tap()
        row(app, "Iris").tap()
        need(app.staticTexts["Renews every month until you cancel. Logging and privacy stay free."])
        XCTAssertLessThan(app.staticTexts["One new flower color every month"].frame.minY, app.staticTexts["Every expected date, rougher further out"].frame.minY, "colors first")
        sleep(1)
        picture("17-paid-screen-from-colors")
    }

    func testAroundTheApp() {
        var app = open("-demo", "five", "-paid", "-widgets", "-today", "2026-12-24")
        sleep(3)
        picture("21-widgets")
        app = open("-demo", "five", "-paid", "-widgets", "-tinted", "-today", "2026-12-24")
        sleep(3)
        picture("21-widgets-one-color")
        app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        need(row(app, "Delete everything"))
        sleep(1)
        picture("22-settings")
        app.swipeUp()
        sleep(1)
        picture("22-settings-lower")
        row(app, "How estimates work").tap()
        need(app.staticTexts["Not birth control, and not medical advice."])
        sleep(1)
        picture("23-how-estimates-work")

        app = open("-demo", "five", "-lock", "-stay-locked", "-today", "2026-12-24")
        need(app.staticTexts["Locked"], 30)
        sleep(1)
        picture("24-locked")
        app = open("-demo", "five", "-lock", "-unlock", "-today", "2026-12-24")
        need(app.staticTexts["Fertile window"], 30)
    }

    func testOtherStates() {
        var app = open("-demo", "gap", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.buttons["See my patterns"])
        sleep(1)
        picture("30-patterns-before-paying")
        app.buttons["Calendar"].tap()
        app.swipeUp()
        sleep(1)
        picture("31-missed-period-question")

        app = open("-demo", "open", "-today", "2027-02-01")
        need(app.staticTexts["Did your period end?"], 30)
        picture("32-end-forgotten")
        app = open("-demo", "five", "-today", "2027-06-01")
        need(app.staticTexts["Time to catch up"], 30)
        picture("33-long-ago")
    }

    /// On iOS 27 Apple's sheet for the subscription sometimes never comes. The second press has to lead somewhere.
    func testThePlanPageThatDoesNotCome() {
        let browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        let app = open("-demo", "five", "-paid", "-no-plan-page", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let manage = row(app, "Manage subscription")
        reach(app, manage)
        manage.tap()
        XCTAssertFalse(browser.wait(for: .runningForeground, timeout: 3), "the first press is for Apple's sheet")
        manage.tap()
        XCTAssertTrue(browser.wait(for: .runningForeground, timeout: 30), "the second press opens Apple's page in the browser")
        picture("34-plan-page-in-the-browser")
        app.activate()
        need(manage)
    }

    func testBiggestText() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-today", "2026-12-24"] + large
        app.launch()
        need(app.buttons["Add my last period"], 30)
        picture("40-big-text-open")
        app.launchArguments = ["-demo", "five", "-today", "2026-12-24"] + large
        app.launch()
        need(app.buttons["Settings"], 30)
        picture("41-big-text-today")
        app.buttons["Calendar"].tap()
        sleep(1)
        picture("42-big-text-calendar")
        app.buttons["Today"].tap()
        for _ in 0..<4 where !app.buttons["My period started"].isHittable { app.swipeUp() }
        app.buttons["My period started"].tap()
        need(app.staticTexts["When did it start?"])
        sleep(1)
        picture("42-big-text-log-the-start")
    }
}
