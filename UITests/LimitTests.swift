import StoreKitTest
import XCTest

/// Where free stops and what the plan opens, tried from every door in the app.
class PlanRobot: Robot {
    func shop() throws -> SKTestSession {
        let session = try SKTestSession(configurationFileNamed: "Cyclamen")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        sleep(3)
        return session
    }

    func openCalendar(_ app: XCUIApplication) {
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        needMonthOnTop(app, "December")
    }

    func openPlanAround(_ app: XCUIApplication) {
        openCalendar(app)
        let door = row(app, "Plan around it")
        // The color key above the tabs has three rows in the largest letters.
        reach(app, door, above: app.buttons["Today"], clear: 140)
        door.tap()
        need(app.buttons["Month after"])
    }

    /// The calendar's last thing without a plan: "February and later".
    func lookAhead(_ app: XCUIApplication) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS 'Look ahead'")).firstMatch }

    /// The colors on "New each month". Settings behind it has a row that also starts with "Cyclamen".
    func color(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND NOT label CONTAINS 'Plus'", name)).firstMatch
    }

    func needPaidPage(_ app: XCUIApplication, line: UInt = #line) {
        need(app.buttons["Not now"], line: line)
        need(app.buttons["Restore"], line: line)
        need(app.staticTexts["Renews every month until you cancel. Logging and privacy stay free."], line: line)
        XCTAssertFalse(app.staticTexts["2027"].exists, "the year ahead is open", line: line)
    }

    func leavePaidPage(_ app: XCUIApplication) { front(app, "Not now").tap(); sleep(1) }
}

final class LimitTests: PlanRobot {
    func testFreeStopsAtTheNextPeriod() { checkFree([]) }
    /// The same limits come back when a plan has ended, and the color goes back too.
    func testFreeStopsThereAgainWhenThePlanHasEnded() { checkFree(["-plan-ended", "-petals", "iris"]) }

    /// The next period is expected on January 9, so everything up to the end of January is free and nothing after it.
    private func checkFree(_ more: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "five", "-today", "2026-12-24"] + more
        app.launch()
        openCalendar(app)
        XCTAssertFalse(app.buttons["Next 12 months"].exists)
        reach(app, lookAhead(app), above: app.buttons["Today"], clear: 56)
        XCTAssertTrue(lookAhead(app).label.contains("February and later"), lookAhead(app).label)
        need(app.buttons["Sunday, January 31"])
        for name in ["February", "February 2027"] { XCTAssertFalse(app.staticTexts[name].exists, name) }
        XCTAssertFalse(app.buttons["Monday, February 1"].exists)
        picture("80-calendar-free-end")
        reach(app, lookAhead(app), above: app.buttons["Today"], clear: 56)
        lookAhead(app).tap()
        needPaidPage(app)
        leavePaidPage(app)
        XCTAssertFalse(app.buttons["Next 12 months"].exists)

        app.buttons["Today"].tap()
        openPlanAround(app)
        need(app.staticTexts["December 2026"])
        XCTAssertFalse(app.buttons["Month before"].isEnabled)
        app.buttons["Month after"].tap()
        need(app.staticTexts["January 2027"])
        // Sixteen days fit nowhere else in January. With a plan the answer is January 17 to February 1, so without one there is none.
        front(app, "Saturday, January 9").tap()
        front(app, "Sunday, January 24").tap()
        need(app.staticTexts["Your period is likely then"])
        XCTAssertFalse(app.staticTexts["Nearest dates that look clear"].exists, "dates after the free months are offered")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label MATCHES %@", ".*Feb \\d+")).count, 0)
        app.buttons["Month after"].tap()
        needPaidPage(app)
        picture("80-plan-around-free-end")
        leavePaidPage(app)
        need(app.staticTexts["January 2027"])
        XCTAssertFalse(app.staticTexts["February 2027"].exists)
        front(app, "Close").tap()

        app.buttons["Patterns"].tap()
        need(app.buttons["See my patterns"])
        for word in ["days, cycle", "days, period", "Your last", "cycle reports", "longer than your usual"] { XCTAssertFalse(text(app, word).exists, word) }
        XCTAssertNotEqual(app.buttons["Patterns"].value as? String, "New cycle report")
        app.buttons["See my patterns"].tap()
        needPaidPage(app)
        leavePaidPage(app)

        app.buttons["Today"].tap()
        app.buttons["Settings"].tap()
        need(app.staticTexts["Settings"])
        for word in ["Manage subscription", "Add a widget", "Renews ", "Stays on until"] { XCTAssertFalse(text(app, word).exists, word) }
        let plan = row(app, "Cyclamen Plus")
        reach(app, plan)
        plan.tap()
        needPaidPage(app)
        leavePaidPage(app)
        let colors = row(app, "New each month")
        reach(app, colors)
        colors.tap()
        need(app.staticTexts["Newest"])
        XCTAssertTrue(color(app, "Cyclamen").isSelected)
        XCTAssertFalse(color(app, "Iris").isSelected)
        color(app, "Iris").tap()
        needPaidPage(app)
        leavePaidPage(app)
        XCTAssertFalse(color(app, "Iris").isSelected)

        app.launchArguments += ["-widgets"]
        app.launch()
        need(text(app, "Open the app"), 30)
        for word in ["Day 13", "to go", "about January"] { XCTAssertFalse(text(app, word).exists, word) }
        picture("80-widgets-free")
    }

    /// Everything that is promised to be free works without meeting the price page.
    func testWhatIsFreeStaysFree() {
        let app = open("-demo", "five", "-plan-ended", "-today", "2026-12-24")
        need(app.staticTexts["Estimated Dec 22 to 27"], 30)
        app.buttons["How was today?"].tap()
        need(app.buttons["Headache"])
        app.buttons["Headache"].tap()
        app.buttons["Save"].tap()
        need(app.buttons["Settings"])
        app.buttons["Settings"].tap()
        for name in ["Show fertile window", "Reminder", "Lock with"] { need(toggle(app, name)) }
        for (name, page) in [("Add older periods", "Tap them in"), ("Page for my doctor", "Share or print"), ("How estimates work", "Your last start date plus"), ("Privacy", "We collect nothing")] {
            let door = row(app, name)
            reach(app, door)
            door.tap()
            need(text(app, page))
            XCTAssertFalse(app.buttons["Restore"].exists, name)
            front(app, ["How estimates work", "Privacy"].contains(name) ? "Back" : "Close").tap()
            sleep(1)
            for _ in 0..<4 { app.swipeDown() }
        }
        front(app, "Close").tap()
        openCalendar(app)
        app.buttons["Saturday, December 19"].tap()
        need(app.buttons["Symptoms, Dec 19"])
        XCTAssertFalse(app.buttons["Restore"].exists)
    }

    /// With the plan: twelve months, everywhere, and not one more.
    func testThePlanOpensTwelveMonths() {
        let app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        openCalendar(app)
        need(app.buttons["Next 12 months"])
        let last = app.buttons["Friday, December 31"]
        for _ in 0..<14 where !last.exists { app.swipeUp(velocity: .fast) }
        need(last)
        for _ in 0..<3 { app.swipeUp() }
        XCTAssertFalse(lookAhead(app).exists)
        XCTAssertFalse(app.buttons["Saturday, January 1"].exists, "a thirteenth month")
        app.buttons["Today"].tap()
        openPlanAround(app)
        app.buttons["Month after"].tap()
        front(app, "Saturday, January 9").tap()
        front(app, "Sunday, January 24").tap()
        need(app.staticTexts["Nearest dates that look clear"])
        need(app.buttons["Jan 17 to Feb 1"])
        for _ in 0..<4 { app.swipeDown() }
        for _ in 0..<11 { front(app, "Month after").tap() }
        need(app.staticTexts["December 2027"])
        XCTAssertFalse(app.buttons["Month after"].isEnabled)
        XCTAssertFalse(app.buttons["Restore"].exists)
        front(app, "Close").tap()
        app.buttons["Patterns"].tap()
        need(app.buttons["All 5 cycle reports"])
        app.launchArguments += ["-widgets"]
        app.launch()
        need(text(app, "Day 13"), 30)
        need(text(app, "16 days to go"))
        need(text(app, "about January 9"))
    }
}

/// Buying and restoring with the finger, the way a customer does.
final class BuyingTests: PlanRobot {
    private func subscribe(_ app: XCUIApplication, line: UInt = #line) throws {
        let pay = app.buttons["Subscribe for $4.99 a month"]
        if #available(iOS 26.3, *), !pay.waitForExistence(timeout: 30) { throw XCTSkip("This simulator's App Store doesn't answer") }
        need(pay, 30, line: line)
        sleep(1)
        pay.tap()
        for _ in 0..<90 where pay.exists || app.buttons["One moment"].exists { sleep(1) }
        XCTAssertFalse(app.buttons["Restore"].exists, "still on the price page after paying", line: line)
    }

    /// Each door leads back to what was asked for.
    func testBuyingFromPlanAroundIt() throws {
        let session = try shop()
        defer { session.clearTransactions() }
        let app = open("-demo", "five", "-today", "2026-12-24")
        openPlanAround(app)
        app.buttons["Month after"].tap()
        app.buttons["Month after"].tap()
        try subscribe(app)
        need(app.staticTexts["January 2027"])
        front(app, "Month after").tap()
        need(app.staticTexts["February 2027"])
        // Still there the next day.
        reopen(app, today: "2026-12-25")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        need(app.buttons["Next 12 months"])
    }

    func testBuyingFromPatterns() throws {
        let session = try shop()
        defer { session.clearTransactions() }
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        app.buttons["See my patterns"].tap()
        try subscribe(app)
        need(app.buttons["All 5 cycle reports"])
    }

    func testBuyingFromTheColors() throws {
        let session = try shop()
        defer { session.clearTransactions() }
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let colors = row(app, "New each month")
        reach(app, colors)
        colors.tap()
        color(app, "Iris").tap()
        try subscribe(app)
        color(app, "Iris").tap()
        XCTAssertTrue(color(app, "Iris").isSelected)
    }

    func testBuyingFromSettings() throws {
        let session = try shop()
        defer { session.clearTransactions() }
        let app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let plan = row(app, "Cyclamen Plus")
        reach(app, plan)
        plan.tap()
        try subscribe(app)
        need(app.staticTexts["2027"])
        front(app, "Close").tap()
        need(row(app, "Manage subscription"))
        XCTAssertFalse(row(app, "Restore purchase").exists)
    }

    /// No plan on this Apple Account: both Restore buttons say so, and nothing opens.
    func testRestoringWithNothingBought() throws {
        let session = try shop()
        defer { session.clearTransactions() }
        let app = open("-demo", "five", "-today", "2026-12-24")
        for name in ["Restore purchase", "Restore"] {
            openRestore(app, name)
            need(app.alerts.firstMatch, 60)
            picture("81-nothing-to-restore")
            try skipWithoutStore(app)
            XCTAssertEqual(app.alerts.firstMatch.label, "This Apple Account has no active plan for this app.", name)
            app.alerts.buttons.firstMatch.tap()
            XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2), "the message comes twice")
            XCTAssertFalse(row(app, "Manage subscription").exists)
        }
    }

    /// Bought on another iPhone, and this one hasn't heard of it.
    func testRestoringAPlanBoughtElsewhere() throws {
        for name in ["Restore purchase", "Restore"] {
            let session = try shop()
            defer { session.clearTransactions() }
            try buyElsewhere(session)
            let app = open("-demo", "five", "-no-news", "-today", "2026-12-24")
            openRestore(app, name)
            if name == "Restore purchase" {
                need(app.alerts.firstMatch, 60)
                try skipWithoutStore(app)
                XCTAssertEqual(app.alerts.firstMatch.label, "Restored. Cyclamen Plus is on.")
                picture("81-restored")
                app.alerts.buttons.firstMatch.tap()
            } else {
                need(app.staticTexts["2027"], 60)
                picture("81-restored-from-the-price-page")
                if app.alerts.firstMatch.exists { app.alerts.buttons.firstMatch.tap() }
                front(app, "Close").tap()
                sleep(2)
                if app.alerts.firstMatch.exists { app.alerts.buttons.firstMatch.tap() }
            }
            need(row(app, "Manage subscription"))
            need(text(app, "Renews "))
            front(app, "Close").tap()
            app.buttons["Calendar"].tap()
            need(app.buttons["Next 12 months"])
        }
    }

    private func buyElsewhere(_ session: SKTestSession) throws {
        let bought = expectation(description: "bought elsewhere")
        let outcome = Outcome()
        Task.detached {
            do { _ = try await session.buyProduct(identifier: "app.cyclamen.ios.plus.monthly") } catch { outcome.problem = error }
            bought.fulfill()
        }
        wait(for: [bought], timeout: 60)
        // The first purchase on a fresh simulator can work and still report an error, because its receipt comes late.
        guard let problem = outcome.problem, !session.allTransactions().contains(where: { $0.state == .purchased }) else { return }
        if #available(iOS 26.3, *) { throw XCTSkip("This simulator's App Store doesn't answer: \(problem)") }
        throw problem
    }

    /// The plan ends while the app is closed, or while another app is in front. Either way it is over the moment someone looks again.
    func testAPlanThatEndedIsOverAtTheNextLook() throws {
        for isClosed in [true, false] {
            let session = try shop()
            defer { session.clearTransactions() }
            try buyElsewhere(session)
            let app = open("-demo", "five", "-today", "2026-12-24")
            need(app.buttons["Calendar"], 30)
            app.buttons["Calendar"].tap()
            need(app.buttons["Next 12 months"], 60)
            if isClosed { app.terminate() } else { XCUIDevice.shared.press(.home); sleep(2) }
            try session.expireSubscription(productIdentifier: "app.cyclamen.ios.plus.monthly")
            sleep(2)
            if isClosed {
                reopen(app, today: "2026-12-24")
                need(app.buttons["Calendar"], 30)
                app.buttons["Calendar"].tap()
            } else {
                app.activate()
            }
            need(app.buttons["Add older periods"], 30)
            for _ in 0..<20 where app.buttons["Next 12 months"].exists { sleep(1) }
            XCTAssertFalse(app.buttons["Next 12 months"].exists, isClosed ? "still on after opening" : "still on after coming back")
            need(lookAhead(app))
        }
    }

    private final class Outcome: @unchecked Sendable { var problem: Error? }

    private func skipWithoutStore(_ app: XCUIApplication) throws {
        if #available(iOS 26.3, *), app.alerts.firstMatch.label.contains("can’t be reached") { throw XCTSkip("This simulator's App Store doesn't answer") }
    }

    /// In Settings, or on the price page that Settings opens.
    private func openRestore(_ app: XCUIApplication, _ name: String) {
        if !row(app, "How estimates work").exists {
            need(app.buttons["Settings"], 30)
            app.buttons["Settings"].tap()
        }
        let door = row(app, name == "Restore" ? "Cyclamen Plus" : name)
        reach(app, door)
        door.tap()
        guard name == "Restore" else { return }
        need(app.buttons["Not now"])
        sleep(1)
        app.buttons["Restore"].tap()
    }
}
