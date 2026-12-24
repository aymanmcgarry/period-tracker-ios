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
        let first = switch part { case .period: 0; case .before: 2; case .fertile: 4; case .after: 6 }
        return [Color(hex: colors.hexes[first]), Color(hex: colors.hexes[first + 1])]
    }
}
