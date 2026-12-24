import StoreKitTest
import XCTest

/// Walks through the app in each language, with a picture of every screen. The "languages" plan puts the translations in first.
/// Buttons are found through the same list of sentences the app is built from.
final class LanguageTests: Robot {
    private var words: [String: [String: String]] = [:]
    private var language = ""
    /// The App Store each language is walked through with. In the EU ones the fertile window must not appear.
    private var store: String { ["es-MX": "MEX", "pt-BR": "BRA", "ja": "JPN", "de": "DEU", "fr": "FRA", "es": "ESP", "it": "ITA", "ko": "KOR", "zh-Hant": "TWN"][language]! }
    private var isInEU: Bool { ["de", "fr", "es", "it"].contains(language) }
    private var cut: [String] = []

    func testSpanish() throws { try walk("es-MX") }
    func testPortuguese() throws { try walk("pt-BR") }
    func testJapanese() throws { try walk("ja") }
    func testGerman() throws { try walk("de") }
    func testFrench() throws { try walk("fr") }
    func testSpanishInSpain() throws { try walk("es") }
    func testItalian() throws { try walk("it") }
    func testKorean() throws { try walk("ko") }
    func testChinese() throws { try walk("zh-Hant") }

    private func say(_ english: String, _ values: String...) -> String {
        var text = words[english]?[language] ?? "not translated: \(english)"
        for (index, value) in values.enumerated() { text = text.replacingOccurrences(of: "{\(index)}", with: value) }
        return text
    }

    private func start(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + (arguments.contains("-store") ? [] : ["-store", store]) + ["-AppleLanguages", "(\(language))", "-AppleLocale", ["ja": "ja_JP", "de": "de_DE", "fr": "fr_FR", "es": "es_ES", "it": "it_IT", "ko": "ko_KR", "zh-Hant": "zh_TW"][language] ?? language.replacingOccurrences(of: "-", with: "_")]
        app.launch()
        return app
    }

    /// The name VoiceOver reads for a day, such as "Sábado, 12 de diciembre".
    private func day(_ number: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language)
        formatter.setLocalizedDateFormatFromTemplate("EEEEMMMMd")
        let text = formatter.string(from: Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: number, hour: 12))!)
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    private func show(_ app: XCUIApplication, _ step: String) throws {
        sleep(1)
        picture("\(step)-\(language)")
        try app.performAccessibilityAudit(for: .textClipped) { issue in
            self.cut.append("\(step): \(issue.element?.label ?? issue.compactDescription)")
            return true
        }
    }

    private func walk(_ code: String) throws {
        language = code
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "words", withExtension: "json"))
        let all = try JSONDecoder().decode([String: [String: [String: String]]].self, from: Data(contentsOf: file))
        words = try XCTUnwrap(all["app"])

        var app = start("-fresh", "-today", "2026-12-24")
        need(app.buttons[say("Add my last period")], 30)
        try show(app, "01-first-open")
        app.buttons[say("Add my last period")].tap()
        need(app.buttons[day(12)])
        app.buttons[day(12)].tap()
        try show(app, "02-last-period")
        app.buttons[day(16)].tap()
        app.buttons[say("Save")].tap()
        need(app.buttons[say("Continue")])
        try show(app, "03-usual-length")
        app.buttons[say("Continue")].tap()
        if isInEU {
            need(app.staticTexts[say("An estimate. Cycles shift.")])
            XCTAssertFalse(app.staticTexts[say("Fertile window")].exists)
        } else {
            need(app.buttons[say("Show my cycle")])
            try show(app, "04-fertile-window")
            app.buttons[say("Show my cycle")].tap()
            need(app.staticTexts[say("Fertile window")])
            XCTAssertTrue(app.staticTexts[say("An estimate, not birth control.")].exists)
        }
        try show(app, "05-today")
        app.buttons[say("Calendar")].tap()
        need(app.staticTexts[say("Want a heads-up?")])
        try show(app, "06-reminder-offer")
        front(app, say("Not now")).tap()
        try show(app, "08-calendar")
        let plan = row(app, say("Plan around it"))
        for _ in 0..<3 where !plan.isHittable { app.swipeUp() }
        plan.tap()
        front(app, day(28)).tap()
        need(app.staticTexts[say("An estimate, not birth control.")])
        try show(app, "28-plan-around-it")
        front(app, say("Close")).tap()
        need(plan)

        app = start("-demo", "five", "-notes", "-today", "2026-12-24")
        need(app.buttons[say("How was today?")], 30)
        app.buttons[say("How was today?")].tap()
        need(app.buttons[say("Cramps")])
        try show(app, "29-how-was-today")
        app.buttons[say("Cancel")].tap()
        app.buttons[say("Patterns")].tap()
        need(app.buttons[say("Page for my doctor")])
        tapAboveTabs(app, say("Page for my doctor"), today: say("Today"))
        need(app.buttons[say("Share or print")])
        try show(app, "20-doctor-page-with-notes")

        if isInEU {
            // The same language on an App Store outside the EU.
            app = start("-demo", "five", "-today", "2026-12-24", "-store", "USA")
            need(app.staticTexts[say("Fertile window")], 30)
            try show(app, "05-today-outside-eu")
        }

        app = start("-demo", "five", "-today", "2027-01-12")
        need(app.buttons[say("My period started")], 30)
        try show(app, "12-late")
        app.buttons[say("My period started")].tap()
        need(app.buttons[say("Save start date")])
        try show(app, "13-log-the-start")
        app.buttons[say("Save start date")].tap()
        need(app.buttons[say("My period ended")])
        try show(app, "14-period-day-one")
        app.buttons[say("My period ended")].tap()
        need(app.buttons[say("Done")])
        try show(app, "15-log-the-end")

        app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons[say("Settings")], 30)
        app.buttons[say("Settings")].tap()
        need(row(app, say("Add older periods")))
        try show(app, "22-settings")
        app.swipeUp()
        try show(app, "22-settings-lower")
        row(app, say("How estimates work")).tap()
        need(app.staticTexts[say("Not birth control, and not medical advice.")])
        XCTAssertEqual(app.staticTexts[say("Fertile window")].exists, !isInEU)
        try show(app, "23-how-estimates-work")
        front(app, say("Back")).tap()
        row(app, say("Privacy")).tap()
        try show(app, "23-privacy")

        let session = try SKTestSession(configurationFileNamed: "Cyclamen")
        session.disableDialogs = true
        session.clearTransactions()
        app = start("-demo", "five", "-today", "2026-12-24")
        need(app.buttons[say("Patterns")], 30)
        app.buttons[say("Patterns")].tap()
        need(app.buttons[say("See my patterns")])
        try show(app, "19-patterns-free")
        app.buttons[say("See my patterns")].tap()
        need(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "4")).firstMatch, 20)
        try show(app, "17-paid-screen")

        app = start("-demo", "five", "-paid", "-today", "2027-02-01")
        need(app.buttons[say("Patterns")], 30)
        app.buttons[say("Patterns")].tap()
        need(app.buttons[say("Page for my doctor")])
        try show(app, "19-patterns")
        app.buttons[say("All {0} cycle reports", "5")].tap()
        need(app.staticTexts[say("Cycle reports")])
        try show(app, "19-cycle-reports")
        front(app, say("Close")).tap()
        need(app.buttons[say("Page for my doctor")])
        tapAboveTabs(app, say("Page for my doctor"), today: say("Today"))
        need(app.buttons[say("Share or print")])
        try show(app, "20-doctor-page")
        front(app, say("Close")).tap()
        app.buttons[say("Calendar")].tap()
        need(app.buttons[say("Next 12 months")])
        app.buttons[say("Next 12 months")].tap()
        need(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "2027")).firstMatch)
        try show(app, "18-year-ahead")
        front(app, say("Close")).tap()
        app.buttons[say("Today")].tap()
        app.buttons[say("Settings")].tap()
        app.swipeUp()
        sleep(1)
        row(app, say("New each month")).tap()
        need(app.staticTexts[say("Newest")])
        try show(app, "25-new-each-month")

        app = start("-demo", "five", "-paid", "-widgets", "-today", "2026-12-24")
        sleep(3)
        try show(app, "21-widgets")

        let list = XCTAttachment(string: cut.joined(separator: "\n"))
        list.name = "cut-off-\(language)"
        list.lifetime = .keepAlways
        add(list)
        XCTAssertTrue(cut.isEmpty, "\n" + cut.joined(separator: "\n"))
    }
}
