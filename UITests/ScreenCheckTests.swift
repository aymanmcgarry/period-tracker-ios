import XCTest

/// Apple's own accessibility check on every screen: contrast, tap size, cut-off text and missing names.
class ScreenCheck: Robot {
    private var found: [String] = []
    private var expected: [String] = []

    override func setUp() { super.setUp(); found = []; expected = [] }

    func check(_ app: XCUIApplication, _ screen: String) throws {
        sleep(1)
        // Right after a launch the check sometimes can't find the app yet ("Invalid target app").
        for wait in [3, 6, 12] {
            do { return try audit(app, screen) } catch { sleep(UInt32(wait)) }
        }
        try audit(app, screen)
    }

    private func audit(_ app: XCUIApplication, _ screen: String) throws {
        try app.performAccessibilityAudit { issue in
            let element = issue.element.map { "\($0.elementType.rawValue) “\($0.label)” \($0.frame)" } ?? "no element"
            let line = "\(screen): \(issue.compactDescription) | \(element)"
            if self.isExpected(issue, screen, app) { self.expected.append(line) } else { self.found.append(line) }
            return true
        }
    }

    /// The only things the check may complain about, each with its reason.
    private func isExpected(_ issue: XCUIAccessibilityAuditIssue, _ screen: String, _ app: XCUIApplication) -> Bool {
        // Calendar squares, tabs and big numbers stop growing on purpose, or a month would not fit. `testBiggestText` shows every screen at the largest size.
        if issue.auditType == .dynamicType { return true }
        // Text the check only sees in the picture: the color key, which VoiceOver skips because every day says what it is.
        // On a small iPhone it goes from one row to four while the check changes the text size, and the old row counts as cut off. PictureTests keeps how it looks.
        guard let element = issue.element else { return issue.auditType == .elementDetection || [.contrast, .textClipped].contains(issue.auditType) && screen.contains("calendar") }
        // iOS 26 shows low sheets a little smaller, so every text there, even one short word, measures as cut off.
        // The "small" plan checks the same sheets on iOS 18, which shows them at full size.
        if #available(iOS 26, *), issue.auditType == .textClipped, Self.lowSheets.contains(screen) { return true }
        // The check misreads some plain white text on pink. The real colors on the screen decide.
        if issue.auditType == .contrast, contrast(in: element.frame) >= 4.5 { return true }
        // A small picture of the printed page. The page itself is checked as a PDF.
        if screen == "doctor page", issue.auditType == .textClipped { return true }
        // Text that has scrolled halfway under the tab bar.
        let tabs = app.buttons["Today"]
        if issue.auditType == .contrast, element.elementType == .staticText, tabs.exists, element.frame.maxY > tabs.frame.minY - 10, element.frame.minY < tabs.frame.minY { return true }
        // One thin letter is too few pixels to measure. A button that can't be used yet is meant to look faded.
        return issue.auditType == .contrast && (element.label.count == 1 || !element.isEnabled)
    }

    private static let lowSheets: Set = ["fix a period", "how was today", "how was a period day", "log the start", "log the end"]

    /// The most common color in this part of the screen against the one that differs most from it, the way WCAG counts contrast.
    private func contrast(in frame: CGRect) -> Double {
        let screen = XCUIScreen.main.screenshot().image, scale = screen.scale
        let part = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
        guard let image = screen.cgImage?.cropping(to: part) else { return 0 }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        guard let context = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return 0 }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        var counts: [Int: Int] = [:]
        for i in stride(from: 0, to: bytes.count, by: 4) { counts[Int(bytes[i]) << 16 | Int(bytes[i + 1]) << 8 | Int(bytes[i + 2]), default: 0] += 1 }
        func light(_ color: Int) -> Double {
            let parts = [color >> 16, color >> 8 & 0xFF, color & 0xFF].map { part -> Double in
                let value = Double(part) / 255
                return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        }
        guard let back = counts.max(by: { $0.value < $1.value })?.key else { return 0 }
        // A few stray pixels don't count as text.
        return counts.filter { $0.value * 400 > image.width * image.height }.keys.map { color in
            let pair = [light(back), light(color)].sorted()
            return (pair[1] + 0.05) / (pair[0] + 0.05)
        }.max() ?? 0
    }

    func report() {
        let list = XCTAttachment(string: (["Needs fixing"] + found + ["", "Expected"] + expected).joined(separator: "\n"))
        list.name = "accessibility-\(name)"
        list.lifetime = .keepAlways
        add(list)
        XCTAssertTrue(found.isEmpty, "\n" + found.joined(separator: "\n"))
    }
}

final class ScreenCheckTests: ScreenCheck {
    func testSetup() throws {
        let app = open("-fresh", "-today", "2026-12-24")
        need(app.buttons["Add my last period"], 30)
        try check(app, "first open")
        app.buttons["Add my last period"].tap()
        app.buttons["Saturday, December 12"].tap()
        app.buttons["Wednesday, December 16"].tap()
        try check(app, "last period")
        app.buttons["Save"].tap()
        try check(app, "usual length")
        app.buttons["Continue"].tap()
        try check(app, "fertile question")
        report()
    }

    func testMainScreens() throws {
        var app = open("-demo", "five", "-offer", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        try check(app, "today")
        app.buttons["Calendar"].tap()
        need(app.buttons["Continue"])
        try check(app, "reminder offer")
        front(app, "Not now").tap()
        need(app.buttons["Saturday, December 12"])
        needMonthOnTop(app, "December")
        try check(app, "calendar")
        let plan = row(app, "Plan around it")
        for _ in 0..<3 where !plan.isHittable { app.swipeUp() }
        plan.tap()
        front(app, "Monday, December 28").tap()
        try check(app, "plan around it")
        front(app, "Close").tap()
        for _ in 0..<3 where !app.buttons["Saturday, December 12"].isHittable { app.swipeDown() }
        app.buttons["Saturday, December 12"].tap()
        need(app.buttons["Save changes"])
        try check(app, "fix a period")

        app = open("-demo", "five", "-notes", "-today", "2026-12-24")
        need(app.buttons["How was today?"], 30)
        try check(app, "today with a note button")
        app.buttons["How was today?"].tap()
        need(app.buttons["Cramps"])
        app.buttons["Cramps"].tap()
        try check(app, "how was today")
        app.buttons["Cancel"].tap()
        app.buttons["Calendar"].tap()
        need(app.buttons["Monday, December 14"])
        try check(app, "calendar with notes")
        // The check changes the text size while it works, which moves the months. Leaving and coming back opens on this month.
        app.buttons["Today"].tap()
        app.buttons["Calendar"].tap()
        needMonthOnTop(app, "December")
        app.buttons["Monday, December 14"].tap()
        need(app.buttons["Flow and symptoms, Dec 14"])
        app.buttons["Flow and symptoms, Dec 14"].tap()
        need(app.buttons["Heavy"])
        try check(app, "how was a period day")

        app = open("-demo", "five", "-today", "2027-01-12")
        need(app.buttons["My period started"], 30)
        try check(app, "late")
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        try check(app, "log the start")
        app.buttons["Save start date"].tap()
        need(app.buttons["My period ended"])
        app.buttons["My period ended"].tap()
        need(app.buttons["Done"])
        try check(app, "log the end")
        report()
    }

    func testPaidScreens() throws {
        var app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.buttons["See my patterns"])
        try check(app, "patterns, not paid")
        app.buttons["See my patterns"].tap()
        need(app.buttons["Restore"])
        try check(app, "paid screen")
        app = open("-demo", "five", "-paid", "-notes", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.buttons["Page for my doctor"])
        try check(app, "patterns")
        app.buttons["All 5 cycle reports"].tap()
        need(app.staticTexts["Cycle reports"])
        try check(app, "cycle reports")
        front(app, "Close").tap()
        tapAboveTabs(app, "Page for my doctor")
        need(app.buttons["Share or print"])
        try check(app, "doctor page")
        front(app, "Close").tap()
        app.buttons["Calendar"].tap()
        need(app.buttons["Next 12 months"])
        app.buttons["Next 12 months"].tap()
        need(app.staticTexts["2027"])
        try check(app, "year ahead")
        report()
    }

    func testSettingsScreens() throws {
        var app = open("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        need(row(app, "Add older periods"))
        try check(app, "settings")
        row(app, "Add older periods").tap()
        need(row(app, "Tap them in"))
        try check(app, "add older")
        front(app, "Close").tap()
        app.swipeUp()
        sleep(1)
        row(app, "New each month").tap()
        need(app.staticTexts["Newest"])
        try check(app, "new each month")
        front(app, "Close").tap()
        row(app, "How estimates work").tap()
        need(app.staticTexts["Not birth control, and not medical advice."])
        try check(app, "how estimates work")
        front(app, "Back").tap()
        row(app, "Privacy").tap()
        need(app.staticTexts["Privacy"])
        try check(app, "privacy")
        app = open("-demo", "five", "-lock", "-stay-locked", "-today", "2026-12-24")
        need(app.staticTexts["Locked"])
        try check(app, "locked")
        report()
    }
}

/// The Mac script switches the iPhone to dark mode before these run.
final class DarkTests: ScreenCheck {
    func testDarkMode() throws {
        var app = open("-demo", "five", "-paid", "-today", "2026-12-24")
        need(app.buttons["Calendar"], 30)
        app.buttons["Calendar"].tap()
        need(app.buttons["Saturday, December 12"])
        needMonthOnTop(app, "December")
        try check(app, "dark calendar")
        picture("43-dark-calendar")
        app.buttons["Patterns"].tap()
        need(app.buttons["Page for my doctor"])
        try check(app, "dark patterns")
        picture("44-dark-patterns")
        app.buttons["Today"].tap()
        app.buttons["Settings"].tap()
        need(row(app, "Add older periods"))
        try check(app, "dark settings")
        picture("45-dark-settings")
        app = open("-fresh", "-today", "2026-12-24")
        need(app.buttons["Add my last period"], 30)
        app.buttons["Add my last period"].tap()
        app.buttons["Saturday, December 12"].tap()
        try check(app, "dark last period")
        picture("46-dark-last-period")
        app.buttons["Wednesday, December 16"].tap()
        app.buttons["Save"].tap()
        app.buttons["Continue"].tap()
        need(app.buttons["Show my cycle"])
        picture("47-dark-fertile-question")
        report()
    }
}
