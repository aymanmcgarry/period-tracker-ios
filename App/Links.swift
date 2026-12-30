import Foundation

/// The public pages and address for this app. Neither may show the owner's name.
enum Links {
    static let contactAddress = "inquiries@jobcatcherapp.com"
    /// The public web page. It must promise the same as `PrivacyView`.
    static let privacyPage = URL(string: "https://jobcatcherapp.com/privacy/cyclamen")!

    static let terms = URL(string: "https://jobcatcherapp.com/terms")!
    /// Where the numbers under "See a doctor if" come from: cycles of 24 to 38 days, bleeding of 8 days at most.
    static let doctor = URL(string: "https://womenshealth.gov/menstrual-cycle/your-menstrual-cycle")!
    static let method = URL(string: "https://support.apple.com/120356")!

    /// Apple's own page for every subscription, for when its sheet inside the app does not come.
    static let subscriptions = URL(string: "https://apps.apple.com/account/subscriptions")!

    static let contact = URL(string: "mailto:\(contactAddress)")!
}
