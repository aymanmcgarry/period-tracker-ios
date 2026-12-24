import Foundation

/// A sentence in the language of the app. `{0}`, `{1}` stand for the values, so each language can put them where it needs them.
/// Every sentence is in `translations/words.json`, and `scripts/words.py` fails when one is missing.
func say(_ sentence: String, _ values: CustomStringConvertible...) -> String {
    var text = Bundle.main.localizedString(forKey: sentence, value: sentence, table: nil)
    for (index, value) in values.enumerated() { text = text.replacingOccurrences(of: "{\(index)}", with: value.description) }
    return text
}

/// Counted things need two sentences in most languages: one for 1 and one for the rest.
func say(_ count: Int, one: String, many: String, _ values: CustomStringConvertible...) -> String {
    var text = say(count == 1 ? one : many, count)
    for (index, value) in values.enumerated() { text = text.replacingOccurrences(of: "{\(index + 1)}", with: value.description) }
    return text
}
