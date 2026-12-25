import SwiftUI

enum Theme {
    static let magenta = Color(hex: 0xD6006C)
    static let magentaDeep = Color(hex: 0xAE0058)
    static let wine = Color(hex: 0x4A0028)
    static let gold = Color(hex: 0xFFB81C)
    static let red = Color(hex: 0xE5132B)
    static let blush = Color(hex: 0xFFE3EE)
    static let onMagenta = Color.white

    // These change in dark mode.
    static let paper = Color(light: 0xFFFFFF, dark: 0x24000F)
    static let pink = Color(light: 0xFFE3EE, dark: 0x3A0A24)
    static let screen = Color(light: 0xFFE3EE, dark: 0x24000F)
    static let card = Color(light: 0xFFFFFF, dark: 0x3A0A24)
    static let ink = Color(light: 0x4A0028, dark: 0xFFE3EE)
    static let soft = Color(light: 0x7A2C52, dark: 0xF0B5D0)
    static let accent = Color(light: 0xC20062, dark: 0xFF7DB8)
    static let line = Color(light: 0xF6D3E2, dark: 0x5C2340)
    static let expected = Color(light: 0xFFC2C9, dark: 0x7A1A30)
    static let onExpected = Color(light: 0x8C0014, dark: 0xFFDDE1)
    static let note = Color(light: 0xFFF1CF, dark: 0x4D3300)
    static let danger = Color(light: 0xB00020, dark: 0xFF8A97)
}

extension Color {
    init(hex: UInt) { self.init(uiColor: UIColor(hex: hex)) }
    init(light: UInt, dark: UInt) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt) {
        self.init(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Font {
    /// Epilogue, for headlines and numbers.
    static func title(_ size: CGFloat, _ style: TextStyle = .title) -> Font { .custom(titleName, size: size * titleScale, relativeTo: style) }
    /// The same at a size that never changes, for widgets, pictures and the doctor page.
    static func fixedTitle(_ size: CGFloat) -> Font { .custom(titleName, fixedSize: size * titleScale) }
    /// Alexandria is wider than Epilogue.
    private static let titleName = isArabic ? "Alexandria-Bold" : "EpilogueRoman-Bold", titleScale: CGFloat = isArabic ? 0.88 : 1

    enum Cut { case medium, semibold, bold }
    /// Hanken Grotesk, for everything else.
    static func text(_ size: CGFloat, _ weight: Cut = .medium, _ style: TextStyle = .body) -> Font {
        .custom(name(weight), size: size, relativeTo: style)
    }
    static func fixedText(_ size: CGFloat, _ weight: Cut) -> Font { .custom(name(weight), fixedSize: size) }

    private static func name(_ weight: Cut) -> String {
        let family = isArabic ? "ReadexPro" : "HankenGrotesk"
        return switch weight { case .medium: "\(family)-Medium"; case .semibold: "\(family)-SemiBold"; case .bold: "\(family)-Bold" }
    }
}

extension Text {
    /// Closer letters for headlines. Arabic letters are joined, and spacing would tear them apart.
    func tight(_ amount: CGFloat) -> Text { isArabic ? self : tracking(amount) }
}
