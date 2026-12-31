import XCTest

/// Moves through the calendar again and again. Once in many times it hung there, on an iPhone with one logged period.
final class ScrollTests: PlanRobot {
    private func isAwake(_ app: XCUIApplication, line: UInt = #line) { XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 20), "the calendar no longer answers", line: line) }

    /// Exactly how it happened: the reminder question goes away, then one finger moves the page up.
    func testFirstMoveAfterTheReminderQuestion() {
        for _ in 0..<16 {
            let app = open("-demo", "one", "-offer", "-today", "2026-12-24")
            need(app.buttons["Calendar"], 30)
            app.buttons["Calendar"].tap()
            need(app.buttons["Continue"])
            front(app, "Not now").tap()
            needMonthOnTop(app, "December")
            for _ in 0..<3 { drag(app, from: app.buttons["Today"].frame.minY - 56) }
            isAwake(app)
        }
    }

    private func upAndDown(_ arguments: String...) {
        let app = XCUIApplication()
        app.launchArguments = arguments + ["-today", "2026-12-24"]
        app.launch()
        openCalendar(app)
        for round in 0..<30 {
            round % 3 == 0 ? app.swipeUp(velocity: .fast) : app.swipeUp()
            drag(app, from: app.buttons["Today"].frame.minY - 56, by: CGFloat(40 + round * 9))
            round % 2 == 0 ? app.swipeDown(velocity: .fast) : app.swipeDown()
            if round % 5 == 4 { app.buttons["Today"].tap(); openCalendar(app) }
        }
        isAwake(app)
        picture("84-after-scrolling-\(arguments[1])")
    }

    func testOnePeriod() { upAndDown("-demo", "one") }
    func testSixPeriods() { upAndDown("-demo", "five") }
    func testWithThePlan() { upAndDown("-demo", "five", "-paid") }
    func testFortyYears() { upAndDown("-demo", "many", "-paid") }
}
