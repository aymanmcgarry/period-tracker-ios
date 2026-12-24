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

    /// The button on the page in front. The page behind a cover can hold one with the same name.
    func front(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        let all = app.buttons.matching(NSPredicate(format: "label == %@", label))
        _ = all.firstMatch.waitForExistence(timeout: 10)
        return all.allElementsBoundByIndex.last { $0.isHittable } ?? all.firstMatch
    }

    /// Rows made of a title and a smaller line read as one label.
    func row(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
    }

    func need(_ element: XCUIElement, _ timeout: TimeInterval = 10, line: UInt = #line) {
        guard !element.waitForExistence(timeout: timeout) else { return }
        picture("99-failed-at-line-\(line)")
        XCTFail("\(element)", line: line)
    }
}
