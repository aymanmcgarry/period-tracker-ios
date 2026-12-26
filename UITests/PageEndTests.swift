import XCTest

/// Scrolls every page from top to end and checks that each sentence on it can be read: not under the clock, not under the buttons
/// at the bottom, not off the side, and not on top of another one. In the normal letters and in the largest.
class PageEnds: PlanRobot {
    var more: [String] { [] }
    private var found: [String] = []

    override func setUp() { super.setUp(); found = [] }
    override func tearDown() { XCTAssertTrue(found.isEmpty, "\n" + found.joined(separator: "\n")); super.tearDown() }

    func start(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + more
        app.launch()
        return app
    }

    private var isPad: Bool { ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]?.hasPrefix("iPad") ?? false }

    /// What says this on the page in front. The page behind it can hold the same words, and comes first.
    private func find(_ app: XCUIApplication, _ words: String) -> XCUIElement {
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words))
        return all.element(boundBy: max(0, all.count - 1))
    }

    /// The first words on a page, never the button with the same name on the page behind it.
    private func title(_ app: XCUIApplication, _ words: String) -> XCUIElement {
        let all = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)), count = all.count
        return count > 0 ? all.element(boundBy: count - 1) : find(app, words)
    }

    /// `lines` go from the first to the very last thing on the page. `bar` is the highest button that stays at the bottom, and its background starts 8 points higher.
    /// Without one, the last line has to stay clear of the bottom edge, where the corners are round.
    func read(_ app: XCUIApplication, _ page: String, _ lines: [String], above bar: XCUIElement? = nil, edge: CGFloat = 12) {
        let screen = app.windows.firstMatch.frame
        if let bar, !bar.waitForExistence(timeout: 10) { found.append("\(page): nothing stays at the bottom"); return }
        _ = text(app, lines[0]).waitForExistence(timeout: 15)
        sleep(1)
        let end = bar.map { $0.frame.minY - 8 } ?? screen.maxY - edge
        for (index, words) in lines.enumerated() {
            if index == 0, title(app, words).frame.minY < (isPad ? 65 : 4) { found.append("\(page): “\(words)” starts under the clock, at \(title(app, words).frame)") }
            scroll(app, to: words, above: end)
            let line = index == 0 ? title(app, words) : find(app, words)
            guard line.exists else { found.append("\(page): “\(words)” is not there"); continue }
            let frame = line.frame
            if frame.maxY > end + 1 {
                found.append("\(page): “\(words)” ends at \(frame.maxY), and only what is above \(end) can be seen")
                picture("91-cut-off-\(page)-\(index)")
            }
            if frame.minX < screen.minX + 6 || frame.maxX > screen.maxX - 6 { found.append("\(page): “\(words)” runs off the side, at \(frame)") }
            if let short = missingInk(frame.intersection(CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: end - screen.minY))) {
                found.append("\(page): “\(words)” can't be read, \(short) at \(frame)")
                picture("91-not-drawn-\(page)-\(index)")
            }
            if frame.height < 8 { found.append("\(page): “\(words)” has no height") }
            guard index > 0 else { continue }
            // Measured again, because the page has moved since.
            let earlier = find(app, lines[index - 1])
            // A long list drops what has scrolled away.
            guard earlier.exists else { continue }
            let above = earlier.frame
            if above.insetBy(dx: 2, dy: 2).intersects(frame.insetBy(dx: 2, dy: 2)), !above.contains(frame), !frame.contains(above) { found.append("\(page): “\(words)” lies on “\(lines[index - 1])”") }
        }
        picture("90-end-of-\(page)")
    }

    /// VoiceOver still finds a line that is cut off, so this looks at the picture: letters stand out from what is behind them, and are not cut to a thin strip.
    private func missingInk(_ frame: CGRect) -> String? {
        let screen = XCUIScreen.main.screenshot().image, scale = screen.scale
        let part = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale).integral
        guard !frame.isEmpty, let image = screen.cgImage?.cropping(to: part) else { return "nothing is drawn" }
        let width = image.width, height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return "no picture" }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        func color(_ x: Int, _ y: Int) -> [Int] {
            let first = (y * width + x) * 4
            return [Int(bytes[first]), Int(bytes[first + 1]), Int(bytes[first + 2])]
        }
        var counts: [[Int]: Int] = [:]
        for y in stride(from: 0, to: height, by: 2) { for x in stride(from: 0, to: width, by: 3) { counts[color(x, y), default: 0] += 1 } }
        guard let back = counts.max(by: { $0.value < $1.value })?.key else { return "no picture" }
        // Rows with a few strong pixels but not a whole line across, which would be a divider.
        var rows = 0
        for y in 0..<height {
            var strong = 0
            for x in 0..<width {
                let here = color(x, y)
                let red: Int = abs(here[0] - back[0]), green: Int = abs(here[1] - back[1]), blue: Int = abs(here[2] - back[2])
                if red + green + blue > 130 { strong += 1 }
            }
            if strong >= 2, strong * 10 < width * 9 { rows += 1 }
        }
        let tall = CGFloat(rows) / scale
        return tall < min(7, frame.height * 0.3) ? "its letters are only \(Int(tall)) points high" : nil
    }

    /// Drags the page up until this is above `end`, or the page no longer moves.
    private func scroll(_ app: XCUIApplication, to words: String, above end: CGFloat) {
        // Little shows above the buttons in the largest letters, and a bigger step would jump over a line.
        let step: CGFloat = end > app.windows.firstMatch.frame.maxY - 20 ? 320 : 140
        var stuck = 0
        for _ in 0..<40 {
            let line = find(app, words), before = line.exists ? line.frame : .null
            if !before.isNull, before.maxY <= end { return }
            drag(app, from: end, by: more.isEmpty ? 200 : step)
            let after = line.exists ? line.frame : .null
            stuck = after == before && !after.isNull ? stuck + 1 : 0
            if stuck == 2 { return }
        }
    }

    func setup() {
        let app = start("-fresh", "-today", "2026-12-24")
        read(app, "first-open", ["Know where you are in your cycle", "Log two dates a month.", "Add my last period"])
        app.buttons["Add my last period"].tap()
        need(app.buttons["Saturday, December 12"])
        reach(app, app.buttons["Saturday, December 12"], above: app.buttons["Save"])
        app.buttons["Saturday, December 12"].tap()
        let last = app.buttons["Wednesday, December 16"]
        reach(app, last, above: app.buttons["Save"])
        last.tap()
        for _ in 0..<2 { app.swipeDown() }
        read(app, "last-period", ["Your last period", "Started", "Ended", "5 days"], above: app.buttons["Save"])
        app.buttons["Save"].tap()
        need(app.buttons["Continue"])
        read(app, "usual-length", ["How long is your cycle, usually?", "From the first day", "Usual cycle length", "After two periods, the app uses"], above: app.buttons["Continue"])
        app.buttons["Continue"].tap()
        need(app.buttons["Show my cycle"])
        read(app, "fertile-question", ["Show your fertile window?", "Yes, show it", "No, just my period", "so don’t use it to prevent pregnancy."], above: app.buttons["Show my cycle"])
    }

    func today() {
        for (arguments, lines) in [
            (["-demo", "five", "-today", "2026-12-24"], ["Thursday, December 24", "Fertile window", "Estimated Dec 22 to 27", "about January 9", "My period started", "How was today?", "An estimate, not birth control."]),
            (["-demo", "five", "-today", "2027-01-12"], ["Tuesday, January 12", "3 days late", "This is common. Cycles shift.", "My period started", "How was today?", "If you could be pregnant, a test can tell you."]),
            (["-demo", "open", "-today", "2027-01-11"], ["Monday, January 11", "Day 3 of your period", "Usually lasts", "My period ended", "How was today?", "Tap when it’s over. You can fix dates later."]),
        ] {
            let app = XCUIApplication()
            app.launchArguments = arguments + more
            app.launch()
            need(app.buttons["Calendar"], 30)
            // The tab bar starts 8 points above its buttons.
            read(app, "today-\(arguments[1])-\(arguments[3])", lines, above: app.buttons["Today"])
        }
    }

    func sheets() {
        let app = start("-demo", "five", "-notes", "-today", "2026-12-24")
        need(app.buttons["Today"], 30)
        reach(app, app.buttons["How was today?"], above: app.buttons["Today"], clear: 12)
        app.buttons["How was today?"].tap()
        need(app.buttons["Cancel"])
        read(app, "how-was-today", ["Tap what fits, or nothing.", "Symptoms", "Headache", "Low mood", "Kept on this iPhone, never in Apple Health or a widget."], above: app.buttons["Save"])
        app.buttons["Cancel"].tap()
        sleep(1)
        for _ in 0..<4 { app.swipeDown() }
        reach(app, app.buttons["My period started"], above: app.buttons["Today"], clear: 12)
        app.buttons["My period started"].tap()
        need(app.buttons["Save start date"])
        read(app, "log-the-start", ["When did it start?", "Dec 23", "Dec 24", "Pick"], above: app.buttons["Save start date"])
        front(app, "Cancel").tap()
        sleep(1)
        openCalendar(app)
        app.buttons["Saturday, December 12"].tap()
        need(app.buttons["Save changes"])
        read(app, "fix-a-period", ["Dec 12 to 16", "It hasn’t ended yet", "Flow and symptoms, Dec 12"], above: app.buttons["Save changes"])
    }

    /// What someone sees after "My period ended": all three lines, whole.
    func savedPeriod() {
        let app = start("-demo", "open", "-today", "2027-01-11")
        need(app.buttons["Today"], 30)
        reach(app, app.buttons["My period ended"], above: app.buttons["Today"], clear: 12)
        app.buttons["My period ended"].tap()
        need(app.buttons["Done"])
        // Six cycles of 27, 29, 29, 28, 28 and 28 days, so 28 days after January 9.
        read(app, "saved", ["Saved. 3 days.", "Sat, Jan 9", "Mon, Jan 11", "about Feb 6"], above: app.buttons["Done"])
    }

    func calendar() {
        let app = start("-demo", "five", "-today", "2026-12-24")
        openCalendar(app)
        // The color key stands above the tabs. VoiceOver skips it, so its height is allowed for: one row, or three in the largest letters.
        let key: CGFloat = more.isEmpty ? 48 : 130, card = lookAhead(app)
        reach(app, card, above: app.buttons["Today"], clear: key)
        XCTAssertLessThanOrEqual(card.frame.maxY, app.buttons["Today"].frame.minY - key, "the last card in the calendar stays under the color key")
        picture("90-end-of-calendar")
    }

    func planAroundAndTheYear() {
        let app = start("-demo", "five", "-paid", "-today", "2026-12-24")
        openPlanAround(app)
        app.buttons["Month after"].tap()
        for day in ["Saturday, January 9", "Tuesday, January 12"] {
            for _ in 0..<8 where !front(app, day).isHittable { drag(app, from: app.windows.firstMatch.frame.maxY - 60) }
            front(app, day).tap()
        }
        // In the largest letters the page is long, and six swipes were not always enough.
        for _ in 0..<14 where find(app, "Plan around it").frame.minY < 12 { app.swipeDown() }
        sleep(1)
        read(app, "plan-around-it", ["Plan around it", "Tap the first and last day of a trip", "January 2027", "Your period is likely then", "Expected Jan 9 to 13.", "Nearest dates that look clear", "An estimate, not birth control."])
        front(app, "Close").tap()
        app.buttons["Today"].tap()
        openCalendar(app)
        app.buttons["Next 12 months"].tap()
        read(app, "year", ["Paler months are less certain.", "Real dates move, often by several days."])
    }

    func patternsWithoutThePlan() {
        let app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        read(app, "patterns-free", ["Your patterns", "How long your cycles and periods really are", "See my patterns", "Part of Cyclamen Plus.", "Seeing a doctor?", "Your dates on one clean page", "Page for my doctor"], above: app.buttons["Today"])
    }

    func patterns() {
        let app = start("-demo", "five", "-paid", "-notes", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        read(app, "patterns", ["Your patterns", "Your last cycle", "All 5 cycle reports", "days, cycle", "Your last 5 cycles, in days", "August, 29 days", "Red is your period.", "Your cycles are close in length", "Page for my doctor"], above: app.buttons["Today"])
        app.buttons["Page for my doctor"].tap()
        need(app.buttons["Share or print"])
        read(app, "doctor", ["For your doctor", "Menstrual history", "Add flow and symptoms"], above: app.buttons["Share or print"])
        front(app, "Close").tap()
        sleep(1)
        app.buttons["Today"].tap()
        app.buttons["Patterns"].tap()
        reach(app, app.buttons["All 5 cycle reports"], above: app.buttons["Today"], clear: 12)
        app.buttons["All 5 cycle reports"].tap()
        read(app, "reports", ["Cycle reports", "Each cycle next to the ones before it.", "Oct 17 to Nov 13", "Sep 18 to Oct 16", "Aug 20 to Sep 17", "Your first full cycle here.", "Your next period came 1 day before the expected day."])
    }

    func settings(_ plan: String) {
        let app = start("-demo", "five", "-reminder", plan, "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let own = plan == "-paid" ? ["Renews ", "Manage subscription", "Hold your Home Screen"] : ["12 months, widgets, patterns, reports", "Restore purchase"]
        read(app, "settings\(plan)", ["Settings", "Lock with", "Show fertile window", "Before your next period", "Tell me", "Add older periods", "Save a copy", "Page for my doctor", "Delete everything", "How estimates work", "Send feedback", "New each month"]
            + own + ["Your dates live on this iPhone. We never see them."])
    }

    func pagesFromSettings() {
        for (name, lines) in [
            ("How estimates work", ["Your last start date plus your average cycle", "Six days, ending about 13 days", "The app leaves room before and after", "It can’t see ovulation.", "A period lasts over 8 days", "Not birth control, and not medical advice.", "When to see a doctor, from the US Office", "The method, from Apple"]),
            ("Privacy", ["We collect nothing.", "iPhone encrypts the file", "Apple Health is off until", "A saved copy and a doctor page", "Anyone who can unlock this iPhone", "Apple handles payments.", "This page on the web"]),
            ("New each month", ["Each monthly update adds one flower color.", "Newest", "Iris", "Earlier", "New colors are part of Cyclamen Plus."]),
        ] {
            let app = start("-demo", "five", "-today", "2026-12-24")
            need(app.buttons["Settings"], 30)
            app.buttons["Settings"].tap()
            let door = row(app, name)
            reach(app, door)
            door.tap()
            sleep(1)
            read(app, name.replacingOccurrences(of: " ", with: "-").lowercased(), lines)
        }
    }

    func olderPeriods() {
        let app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons["Settings"], 30)
        app.buttons["Settings"].tap()
        let door = row(app, "Add older periods")
        reach(app, door)
        door.tap()
        need(app.buttons["Skip for now"])
        read(app, "add-older", ["Two or three past periods make the estimates yours", "Tap them in", "Open a saved copy", "Apple asks first, and you pick what to share."], above: app.buttons["Skip for now"])
        row(app, "Tap them in").tap()
        need(app.staticTexts["Add a period"])
        read(app, "add-a-period", ["Add a period", "Tap the first day", "Then the last day"], above: app.buttons["Save"])
    }

    func pricePage() {
        let app = start("-demo", "five", "-offer", "-today", "2026-12-24")
        need(app.buttons["Patterns"], 30)
        app.buttons["Patterns"].tap()
        need(app.buttons["Not now"])
        read(app, "reminder-offer", ["Want a heads-up?", "It never says the word period.", "Two days to go.", "Tell me", "At"], above: app.buttons["Continue"])
        app.buttons["Not now"].tap()
        need(app.buttons["See my patterns"])
        reach(app, app.buttons["See my patterns"], above: app.buttons["Today"], clear: 12)
        app.buttons["See my patterns"].tap()
        need(app.buttons["Close"])
        sleep(4)
        let gains = ["Plan the year ahead", "Every expected date, rougher further out", "Widgets, and patterns in your cycles", "A report after each cycle", "One new flower color every month"]
        let foot = ["Renews every month until you cancel.", "Not now", "Restore", "Terms", "Privacy"]
        let pay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Subscribe for' OR label BEGINSWITH 'Can’t reach the App Store'")).firstMatch
        if more.isEmpty {
            // The price stands above the button when Apple has given one.
            let price = app.descendants(matching: .any)["$4.99 a month"].firstMatch
            read(app, "price-page", gains, above: price.exists ? price : pay)
            read(app, "price-page-foot", foot, edge: 0)
        } else {
            need(pay, 30)
            read(app, "price-page", gains + foot)
        }
    }
}

final class PageEndTests: PageEnds {
    func testSetup() { setup() }
    func testToday() { today() }
    func testSheets() { sheets() }
    func testSavedPeriod() { savedPeriod() }
    func testCalendar() { calendar() }
    func testPlanAroundAndTheYear() { planAroundAndTheYear() }
    func testPatternsWithoutThePlan() { patternsWithoutThePlan() }
    func testPatterns() { patterns() }
    func testSettingsWithThePlan() { settings("-paid") }
    func testSettingsWithoutThePlan() { settings("-plan-ended") }
    func testPagesFromSettings() { pagesFromSettings() }
    func testOlderPeriods() { olderPeriods() }
    func testPricePage() { pricePage() }
}

final class PageEndLargestTests: PageEnds {
    override var more: [String] { ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
    func testSetup() { setup() }
    func testToday() { today() }
    func testSheets() { sheets() }
    func testSavedPeriod() { savedPeriod() }
    func testCalendar() { calendar() }
    func testPlanAroundAndTheYear() { planAroundAndTheYear() }
    func testPatternsWithoutThePlan() { patternsWithoutThePlan() }
    func testPatterns() { patterns() }
    func testSettingsWithThePlan() { settings("-paid") }
    func testSettingsWithoutThePlan() { settings("-plan-ended") }
    func testPagesFromSettings() { pagesFromSettings() }
    func testOlderPeriods() { olderPeriods() }
    func testPricePage() { pricePage() }
}
