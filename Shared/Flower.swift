import SwiftUI

/// One petal per day of the cycle. Today's petal is white and longer.
struct Flower: View {
    enum Part { case period, before, fertile, after }

    let petals: [Part]
    /// 1 is the first petal. Empty when no day should stand out.
    var today: Int?
    var middle: CGFloat = 0.2
    var spread: CGFloat = 1
    /// For widgets that iPhone paints in one color, where only see-through shades can tell petals apart.
    var oneColor = false
    var colors = PetalColor.cyclamen

    static func whole(_ colors: PetalColor) -> Flower {
        var flower = plain
        flower.colors = colors
        return flower
    }

    /// The plain flower, which says nothing about anyone's dates.
    static let plain = Flower(petals: (1...28).map { $0 <= 5 ? .period : $0 < 11 ? .before : $0 <= 16 ? .fertile : .after })

    init(petals: [Part], today: Int? = nil, middle: CGFloat = 0.2, spread: CGFloat = 1) {
        self.petals = petals; self.today = today; self.middle = middle; self.spread = spread
    }

    init(_ estimate: Estimate, marksToday: Bool = true) {
        let count = max(15, estimate.cycleLength)
        var bleeding = estimate.periodDays
        if let last = estimate.journal.last { bleeding = last.length ?? max(bleeding, min(estimate.cycleDay ?? 1, Estimate.openPeriodDays)) }
        var fertile: ClosedRange<Int>?
        if estimate.journal.showsFertileWindow, let start = estimate.journal.last?.start, let window = estimate.fertileWindow {
            fertile = (window.lowerBound - start + 1)...(window.upperBound - start + 1)
        }
        petals = (1...count).map { day in
            if day <= bleeding { return .period }
            if let fertile { return fertile.contains(day) ? .fertile : day < fertile.lowerBound ? .before : .after }
            return day <= count / 2 ? .before : .after
        }
        today = marksToday ? estimate.cycleDay.map { min($0, count) } : nil
    }

    private static func shade(_ part: Part) -> Double {
        switch part { case .period: 0.62; case .before: 0.22; case .fertile: 0.42; case .after: 0.3 }
    }

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            context.translateBy(x: size.width / 2, y: size.height / 2)
            let order = petals.indices.filter { $0 + 1 != today } + petals.indices.filter { $0 + 1 == today }
            for index in order {
                var petal = context
                petal.rotate(by: .degrees(Double(index) * 360 / Double(petals.count)))
                let isToday = index + 1 == today, part = petals[index]
                let reach: CGFloat = isToday ? 1.1 : part == .period || part == .fertile ? 0.97 : 0.84
                let base = side * middle * 0.5, tip = side * 0.43 * reach
                let path = Self.petal(width: side * 0.078 * 28 / CGFloat(petals.count) * spread, base: base, tip: tip)
                petal.fill(path, with: isToday ? .color(.white) : oneColor ? .color(.white.opacity(Self.shade(part))) : .linearGradient(
                    Gradient(colors: gradient(part)), startPoint: CGPoint(x: 0, y: -base), endPoint: CGPoint(x: 0, y: -tip)))
                if oneColor { continue }
                petal.stroke(path, with: .color(Color(red: 70 / 255, green: 0, blue: 40 / 255, opacity: 0.28)), lineWidth: side * 0.0022)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private static func petal(width w: CGFloat, base r: CGFloat, tip l: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 0, y: -r))
            p.addCurve(to: CGPoint(x: -w * 0.15, y: -l), control1: CGPoint(x: -w * 0.9, y: -r - (l - r) * 0.35), control2: CGPoint(x: -w * 1.25, y: -l * 0.86))
            p.addCurve(to: CGPoint(x: 0, y: -r), control1: CGPoint(x: w * 0.95, y: -l * 0.98), control2: CGPoint(x: w * 1.05, y: -r - (l - r) * 0.45))
            p.closeSubpath()
        }
    }
}

extension Flower {
    private func gradient(_ part: Part) -> [Color] {
        let hexes: (UInt, UInt) = switch (colors, part) {
        case (.cyclamen, .period): (0xC4001A, 0xFF3B3B)
        case (.cyclamen, .before): (0xFF8FC0, 0xFFD0E4)
        case (.cyclamen, .fertile): (0xFF9A00, 0xFFE14A)
        case (.cyclamen, .after): (0x8E1BD1, 0xD98BFF)
        case (.iris, .period): (0x2A1AA0, 0x5A4BFF)
        case (.iris, .before): (0x9C8CFF, 0xD2C8FF)
        case (.iris, .fertile): (0xFFB000, 0xFFE66B)
        case (.iris, .after): (0x0068B8, 0x4CC3FF)
        case (.camellia, .period): (0x8E0020, 0xD91E38)
        case (.camellia, .before): (0xFF8C7A, 0xFFC6B5)
        case (.camellia, .fertile): (0xFFC23A, 0xFFEA9A)
        case (.camellia, .after): (0xFF4F2E, 0xFF9670)
        case (.daffodil, .period): (0xF04E00, 0xFF8A1A)
        case (.daffodil, .before): (0xFFD54A, 0xFFEFA0)
        case (.daffodil, .fertile): (0x00935C, 0x6FE0A0)
        case (.daffodil, .after): (0xE89B00, 0xFFC93A)
        case (.tulip, .period): (0x5410A8, 0x9A48FF)
        case (.tulip, .before): (0xFF86BE, 0xFFC4DE)
        case (.tulip, .fertile): (0xFF6A00, 0xFFC04D)
        case (.tulip, .after): (0xB312C9, 0xF573F5)
        case (.poppy, .period): (0xC4001A, 0xFF4A2B)
        case (.poppy, .before): (0xFFA78C, 0xFFD6C4)
        case (.poppy, .fertile): (0x1F9E60, 0x92E8AC)
        case (.poppy, .after): (0xFF7200, 0xFFB04A)
        case (.hydrangea, .period): (0x1A3CC0, 0x4B80FF)
        case (.hydrangea, .before): (0x7CCBF7, 0xC4EAFF)
        case (.hydrangea, .fertile): (0xFFC91A, 0xFFF08A)
        case (.hydrangea, .after): (0x5646D6, 0xA096FF)
        }
        return [Color(hex: hexes.0), Color(hex: hexes.1)]
    }
}
