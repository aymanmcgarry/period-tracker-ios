import Foundation

/// Arabic is written from right to left, joins its letters, has its own digits in some countries and six ways to count.
let isArabic = Bundle.main.preferredLocalizations.first?.hasPrefix("ar") == true

/// A sentence in the language of the app. `{0}`, `{1}` stand for the values, so each language can put them where it needs them.
/// Every sentence is in `translations/words.json`, and `scripts/words.py` fails when one is missing.
func say(_ sentence: String, _ values: CustomStringConvertible...) -> String { fill(sentence, values) }

/// Counted things need two sentences in most languages: one for 1 and one for the rest.
func say(_ count: Int, one: String, many: String, _ values: CustomStringConvertible...) -> String { fill(count == 1 ? one : many, [count] + values) }

private func fill(_ sentence: String, _ values: [CustomStringConvertible]) -> String {
    var text = Bundle.main.localizedString(forKey: sentence, value: sentence, table: nil)
    if isArabic, let count = values.first as? Int { text = Bundle.main.localizedString(forKey: "\(sentence)#\(arabicCount(count))", value: text, table: nil) }
    for (index, value) in values.enumerated() { text = text.replacingOccurrences(of: "{\(index)}", with: (value as? Int).map(digits) ?? value.description) }
    return text
}

/// 24, or ٢٤ where Arabic uses its own digits.
func digits(_ number: Int) -> String { isArabic ? number.formatted(.number.grouping(.never)) : String(number) }

/// The six forms a counted word takes in Arabic: يوم واحد, يومين, 3 أيام, 11 يومًا, 100 يوم.
func arabicCount(_ count: Int) -> String {
    switch (count, count % 100) {
    case (0, _): "zero"
    case (1, _): "one"
    case (2, _): "two"
    case (_, 3...10): "few"
    case (_, 11...99): "many"
    default: "other"
    }
}
