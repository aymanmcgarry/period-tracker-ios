import XCTest

/// Opens the app in another language, finds buttons through the list of sentences the app is built from, and looks for text that doesn't fit.
class LanguageRobot: Robot {
    private var words: [String: [String: String]] = [:], counts: [String: [String: String]] = [:]
    private(set) var language = ""
    var problems: [String] = []
    /// Changed by the Arabic tests.
    var region: String?, more: [String] = []
    var store: String { "USA" }
    var isArabic: Bool { language == "ar" }

    private var locale: String {
        region ?? ["ja": "ja_JP", "de": "de_DE", "fr": "fr_FR", "es": "es_ES", "it": "it_IT", "ko": "ko_KR", "zh-Hant": "zh_TW"][language] ?? language.replacingOccurrences(of: "-", with: "_")
    }

    func speak(_ code: String) throws {
        language = code
        let file = try XCTUnwrap(Bundle(for: LanguageRobot.self).url(forResource: "words", withExtension: "json"))
        let all = try JSONDecoder().decode([String: [String: [String: String]]].self, from: Data(contentsOf: file))
        words = try XCTUnwrap(all["app"])
        counts = try XCTUnwrap(all["arabic counts"])
    }

    func say(_ english: String, _ values: String...) -> String {
        var text = words[english]?[language] ?? "not translated: \(english)"
        for (index, value) in values.enumerated() { text = text.replacingOccurrences(of: "{\(index)}", with: value) }
        return text
    }

    /// A counted sentence, which in Arabic changes with the number.
    func say(_ english: String, count: Int) -> String {
        let form = switch count { case 1: "one"; case 2: "two"; case 3...10: "few"; default: "many" }
        let text = (isArabic ? counts[english]?[form] : nil) ?? say(english)
        return text.replacingOccurrences(of: "{0}", with: digits(count))
    }

    func digits(_ number: Int) -> String { isArabic ? number.formatted(.number.grouping(.never).locale(Locale(identifier: locale))) : String(number) }

    func start(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + (arguments.contains("-store") ? [] : ["-store", store]) + ["-AppleLanguages", "(\(language))", "-AppleLocale", locale] + more
        app.launch()
        return app
    }

    /// The name VoiceOver reads for a day, such as "Sábado, 12 de diciembre".
    func day(_ number: Int, _ month: Int = 12, _ year: Int = 2026) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: isArabic ? locale : language)
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.setLocalizedDateFormatFromTemplate("EEEEMMMMd")
        let text = formatter.string(from: Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: number, hour: 12))!)
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    func show(_ app: XCUIApplication, _ step: String) throws {
        sleep(1)
        picture("\(step)-\(region ?? language)")
        // iPhones without a Home button show low sheets a little smaller, so everything there measures as cut off. The iPhone SE runs check those.
        let isLowSheet = app.frame.height > 700 && ["10", "13", "15", "29", "30"].contains { step.hasPrefix($0) }
        // Arabic letters are taller than their line, so whole words measure as cut off on the start sheet, the small picture of the doctor page and the drawn widgets. Those are looked at by eye.
        let isTallScript = isArabic && ["13", "20", "21"].contains { step.hasPrefix($0) }
        if !isLowSheet, !isTallScript { try app.performAccessibilityAudit(for: .textClipped) { issue in
            self.problems.append("\(step): cut off: \(issue.element?.label ?? issue.compactDescription)")
            return true
        } }
        if isArabic { look(at: try app.snapshot(), in: app.frame, step) }
    }

    /// Names that stay in Latin letters, and addresses.
    private static let latin = #"Cyclamen|Plus|iPhone|iCloud|App Store|Apple|\S+@\S+"#

    /// English left over, or something outside the screen.
    private func look(at element: XCUIElementSnapshot, in screen: CGRect, _ step: String) {
        if element.elementType == .statusBar || element.elementType == .keyboard { return }
        if [.staticText, .button, .switch].contains(element.elementType), !element.label.isEmpty {
            if element.label.replacingOccurrences(of: Self.latin, with: "", options: .regularExpression).range(of: "[A-Za-z]{2}", options: .regularExpression) != nil { problems.append("\(step): not in Arabic: \(element.label)") }
            if element.frame.width > 0, element.frame.minX < screen.minX - 1 || element.frame.maxX > screen.maxX + 1 {
                problems.append("\(step): outside the screen: \(element.label) \(element.frame)")
            }
        }
        for child in element.children { look(at: child, in: screen, step) }
    }

    /// Writes down everything found and fails if there was anything.
    func finish() {
        let found = problems.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.joined(separator: "\n")
        let list = XCTAttachment(string: found)
        list.name = "problems-\(region ?? language)"
        list.lifetime = .keepAlways
        add(list)
        XCTAssertTrue(found.isEmpty, "\n" + found)
    }
}
