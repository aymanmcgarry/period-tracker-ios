import Foundation

/// PLACEHOLDERS. Both must be filled in before the app goes to Apple: `scripts/before_submitting.py` fails until they are.
/// Neither may show the owner's name.
enum Links {
    /// For example "help@example.com". Settings shows a Contact row once this is set.
    static let contactAddress: String? = nil // PLACEHOLDER
    /// The public web page with the same words as `PrivacyView`.
    static let privacyPage: URL? = nil // PLACEHOLDER

    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let method = URL(string: "https://support.apple.com/120356")!

    static var contact: URL? { contactAddress.flatMap { URL(string: "mailto:\($0)") } }
}
