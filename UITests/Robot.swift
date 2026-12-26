import XCTest

/// What every screen test needs: open the app on a chosen day, wait for things, take pictures.
class Robot: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func open(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    func picture(_ step: String) {
        let image = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .medium)
        image.name = step
        image.lifetime = .keepAlways
        add(image)
    }

    /// Closes the app and opens it again with what it saved, like the next day in someone's pocket.
    func reopen(_ app: XCUIApplication, today: String, _ more: String...) {
        app.terminate()
        app.launchArguments = ["-today", today] + more
        app.launch()
    }

    /// Anything on the screen that says this, also when it is only a part of a row.
    func text(_ app: XCUIApplication, _ words: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }

    func toggle(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    func flip(_ element: XCUIElement) {
        let inside = element.switches.firstMatch
        inside.exists ? inside.tap() : element.tap()
    }

    /// Moves the page up a little, with the finger starting just above `bottom`.
    func drag(_ app: XCUIApplication, from bottom: CGFloat, by distance: CGFloat = 200) {
        let frame = app.windows.firstMatch.frame
        let finger = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.width / 2, dy: bottom - frame.minY - 24))
        finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -distance)), withVelocity: .default, thenHoldForDuration: 0.15)
    }

    /// Scrolls until this can be tapped and nothing at the bottom lies over it.
    func reach(_ app: XCUIApplication, _ element: XCUIElement, above bar: XCUIElement? = nil, clear: CGFloat = 8, line: UInt = #line) {
        let end = (bar?.frame.minY ?? app.windows.firstMatch.frame.maxY - 34) - clear
        for _ in 0..<30 where !element.exists || element.frame.maxY > end { drag(app, from: end) }
        need(element, 3, line: line)
    }

    /// The button on the page in front. The page behind a cover can hold one with the same name.
    func front(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label))
        _ = all.firstMatch.waitForExistence(timeout: 10)
        return all.allElementsBoundByIndex.last { $0.isHittable } ?? all.firstMatch
    }

    /// The calendar opens with this month at the top and the page straight.
    func needMonthOnTop(_ app: XCUIApplication, _ month: String, line: UInt = #line) {
        need(app.staticTexts[month], line: line)
        sleep(1)
        let place = app.staticTexts[month].frame
        // On an iPad the window buttons end at 65. The iPhone Duo has its clock at the side, so a page starts almost at the top.
        let isPad = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]?.hasPrefix("iPad") ?? false
        XCTAssertTrue(((isPad ? 65 : 4)...160).contains(place.minY) && place.minX >= 20, "\(month) is at \(place)", line: line)
    }

    /// Rows made of a title and a smaller line read as one label.
    func row(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
    }

    /// Scrolls until the button is above the tab bar. On a small iPhone it can start under it, where a tap lands on a tab instead.
    func tapAboveTabs(_ app: XCUIApplication, _ label: String, today: String = "Today") {
        let button = app.buttons[label]
        for _ in 0..<4 where button.frame.maxY > app.buttons[today].frame.minY - 12 { app.swipeUp() }
        button.tap()
    }

    /// Taps "Continue" until Apple's notification question shows.
    /// A new iOS 27 simulator can take three minutes to start its notification service and shows no question before that. The simulator's own log says when it is ready.
    func askForNotifications(_ app: XCUIApplication, _ question: XCUIElement, line: UInt = #line) {
        for _ in 0..<6 {
            app.buttons["Continue"].tap()
            if question.waitForExistence(timeout: 10) { return }
            guard #available(iOS 27, *) else { break }
            sleep(30)
            if question.exists { return }
        }
        need(question, line: line)
    }

    func need(_ element: XCUIElement, _ timeout: TimeInterval = 10, line: UInt = #line) {
        guard !element.waitForExistence(timeout: timeout) else { return }
        picture("99-failed-at-line-\(line)")
        XCTFail("\(element)", line: line)
    }
}
