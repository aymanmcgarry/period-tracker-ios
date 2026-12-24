import StoreKitTest
import XCTest

/// Walks through all 24 steps the way a person would, and takes a picture of each.
final class TourTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func need(_ element: XCUIElement, _ timeout: TimeInterval = 10, line: UInt = #line) { XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element)", line: line) }

    func testSetupReminderAndCalendar() {
        let app = start("-fresh", "-today", "2026-12-24")
        need(app.buttons["Add my last period"], 30)
        snap("01-first-open")
        app.buttons["Add my last period"].tap()
        need(app.buttons["Saturday, December 12"])
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Saturday, December 12"].tap()
        app.buttons["Wednesday, December 16"].tap()
        snap("02-last-period")
        app.buttons["Save"].tap()
        need(app.buttons["Continue"])
        snap("03-usual-length")
        app.buttons["Continue"].tap()
        need(app.buttons["Show my cycle"])
        snap("04-fertile-window")
        app.buttons["Show my cycle"].tap()
        need(app.staticTexts["Fertile window"])
        XCTAssertTrue(app.staticTexts["Estimated Dec 22 to 27"].exists)
        XCTAssertTrue(app.staticTexts["An estimate, not birth control."].exists)
        snap("05-today")

        app.buttons["Calendar"].tap()
        need(app.staticTexts["Want a heads-up?"])
        sleep(1)
        snap("06-reminder-offer")
        app.buttons["Turn on"].tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        need(allow)
        snap("07-iphone-asks")
        allow.tap()
        need(app.staticTexts["December"])
        sleep(1)
        snap("08-calendar-first-month")
        app.swipeUp()
        snap("08-calendar-older-card")
        app.buttons["Add older periods"].firstMatch.tap()
        need(button(app, "Tap them in"))
        sleep(1)
        snap("09-add-older")
        button(app, "Tap them in").tap()
        need(app.buttons["Saturday, November 14"])
        app.buttons["Saturday, November 14"].tap()
        app.buttons["Wednesday, November 18"].tap()
        sleep(1)
        snap("09-tap-them-in")
        app.buttons["Save"].tap()
        need(app.staticTexts["1 period added."])
        app.buttons["Done"].tap()
    }

    func testCalendarAndFixingAPeriod() {
        let app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        let day = app.buttons["Saturday, December 12"]
        need(day)
        sleep(1)
        snap("08-calendar")
        XCTAssertEqual(day.value as? String, "Period")
        day.tap()
        need(app.staticTexts["Dec 12 to 16"])
        sleep(1)
        snap("10-fix-a-period")
        app.buttons["Delete this period"].tap()
        need(app.buttons["Delete"])
        app.buttons["Delete"].tap()
        need(day)
        sleep(1)
        XCTAssertNotEqual(day.value as? String, "Period")
    }

    func testDueLateAndLogging() {
        var app = start("-demo", "five", "-today", "2027-01-09")
        need(app.staticTexts["Period due today"], 30)
        snap("11-period-due")
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        sleep(1)
        snap("13-log-the-start")
        app.buttons["Save start date"].tap()
        need(app.staticTexts["Day 1 of your period"])

        app = start("-demo", "five", "-today", "2027-01-12")
        need(app.staticTexts["3 days late"], 30)
        snap("12-late")

        app = start("-demo", "open", "-today", "2027-01-11")
        need(app.staticTexts["Day 3 of your period"], 30)
        snap("14-during")

        app = start("-demo", "open", "-today", "2027-01-13")
        need(app.buttons["My period ended"], 30)
        app.buttons["My period ended"].tap()
        need(app.staticTexts["Saved. 5 days."])
        sleep(1)
        snap("15-log-the-end")
        app.buttons["Change dates"].tap()
        need(app.buttons["Save changes"])
    }

    func testLookingAheadAndPaying() throws {
        let session = try SKTestSession(configurationFileNamed: "Shop")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        var app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        need(app.staticTexts["December"])
        let ahead = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Look ahead'")).firstMatch
        for _ in 0..<6 where !(ahead.exists && ahead.isHittable) { app.swipeUp() }
        sleep(1)
        snap("16-look-further-ahead")
        ahead.tap()
        let pay = app.buttons["Unlock for $14.99, once"]
        need(pay, 20)
        sleep(1)
        snap("17-paid-screen")
        pay.tap()
        need(app.staticTexts["2027"], 20)
        sleep(1)
        snap("18-year-ahead")
        app.buttons["Close"].tap()

        app = start("-demo", "five", "-paid", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.staticTexts["Your patterns"])
        sleep(1)
        snap("19-patterns")
        app.buttons["Page for my doctor"].tap()
        need(app.staticTexts["For your doctor"])
        need(app.buttons["Share or print"])
        sleep(1)
        snap("20-doctor-page")
        session.clearTransactions()
    }

    func testAroundTheApp() {
        var app = start("-demo", "five", "-paid", "-widgets", "-today", "2026-12-24")
        sleep(3)
        snap("21-widgets")
        app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        need(button(app, "Delete everything"))
        sleep(1)
        snap("22-settings")
        app.swipeUp()
        sleep(1)
        snap("22-settings-lower")
        button(app, "How estimates work").tap()
        need(app.staticTexts["Not birth control, and not medical advice."])
        sleep(1)
        snap("23-how-estimates-work")

        app = start("-demo", "five", "-lock", "-today", "2026-12-24")
        sleep(3)
        snap("24-locked")
        app = start("-demo", "five", "-lock", "-unlock", "-today", "2026-12-24")
        need(app.staticTexts["Fertile window"], 30)
    }

    func testOtherStates() {
        var app = start("-demo", "gap", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.buttons["See my patterns"])
        sleep(1)
        snap("30-patterns-before-paying")
        app.buttons["Calendar"].tap()
        app.swipeUp()
        sleep(1)
        snap("31-missed-period-question")

        app = start("-demo", "open", "-today", "2027-02-01")
        need(app.staticTexts["Did your period end?"], 30)
        snap("32-end-forgotten")
        app = start("-demo", "five", "-today", "2027-06-01")
        need(app.staticTexts["Time to catch up"], 30)
        snap("33-long-ago")
    }

    func testBigTextAndDarkMode() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-today", "2026-12-24"] + large
        app.launch()
        need(app.buttons["Add my last period"], 30)
        snap("40-big-text-open")
        app.launchArguments = ["-demo", "five", "-today", "2026-12-24"] + large
        app.launch()
        need(app.buttons["Settings"], 30)
        snap("41-big-text-today")
        app.buttons["Calendar"].tap()
        sleep(1)
        snap("42-big-text-calendar")

        XCUIDevice.shared.appearance = .dark
        app.launchArguments = ["-demo", "five", "-paid", "-today", "2026-12-24"]
        app.launch()
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        sleep(1)
        snap("43-dark-calendar")
        app.buttons["Patterns"].tap()
        sleep(1)
        snap("44-dark-patterns")
        XCUIDevice.shared.appearance = .light
    }
}
