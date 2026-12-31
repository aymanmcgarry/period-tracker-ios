import SwiftUI

struct BigButton: ButtonStyle {
    let fill: Color, ink: Color
    @Environment(\.isEnabled) private var isEnabled
    init(_ fill: Color = Theme.magenta, _ ink: Color = .white) { self.fill = fill; self.ink = ink }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.text(18, .bold)).multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 56).padding(.horizontal, 16)
            .background(fill, in: .rect(cornerRadius: 28)).foregroundStyle(ink)
            .opacity(isEnabled ? configuration.isPressed ? 0.8 : 1 : 0.4)
            .contentShape(.rect(cornerRadius: 28))
    }
}

struct QuietButton: ButtonStyle {
    var ink = Theme.accent
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.text(16, .bold)).foregroundStyle(ink)
            .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Days to come can't be tapped, but iPhone's usual fading would make their estimates hard to read.
struct DayButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.6 : 1) }
}

struct CircleButton: View {
    let symbol: String, label: String
    var fill = Theme.pink, ink = Theme.ink, size: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size * 0.38, weight: .bold)).foregroundStyle(ink)
                .frame(width: size, height: size).background(fill, in: .circle)
        }
        .accessibilityLabel(say(label))
    }
}

/// An iPhone app on an iPad runs in a window, and since iOS 26 Apple's window buttons lie on its top left corner, over the title.
enum WindowButtons {
    static let height: CGFloat = {
        guard #available(iOS 26, *) else { return 0 }
        var system = utsname()
        uname(&system)
        let machine = withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        // A simulator gives the Mac's name there and the real one here.
        return (ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? machine).hasPrefix("iPad") ? 34 : 0
    }()
}

extension View {
    /// Keeps scrolling text from showing through the clock, and the top of the page clear of an iPad's window buttons.
    func clockCover(_ fill: Color) -> some View {
        safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 1 + WindowButtons.height).background { fill.ignoresSafeArea(edges: [.top, .horizontal]) } }
    }
}

/// A screen with a round button on top, scrolling content, and buttons that stay at the bottom.
struct Page<Content: View, Bottom: View>: View {
    var fill = Theme.paper
    var symbol = "xmark", label = "Close", chip = Theme.pink
    var leading = false
    /// Sits beside the round button.
    var title: String?
    let close: () -> Void
    @ViewBuilder let content: Content
    @ViewBuilder let bottom: Bottom
    @State private var isShort = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    if leading { button }
                    if let title { Text(say(title)).font(.title(31)).tight(-0.9).foregroundStyle(Theme.ink).padding(.top, 4).accessibilityAddTraits(.isHeader) }
                    Spacer()
                    if !leading { button }
                }
                .padding(.top, 8)
                content
            }
            .padding(.horizontal, 28).padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .clockCover(fill)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Without buttons there is no bar, so the text runs to the bottom of the screen.
            if Bottom.self != EmptyView.self {
                VStack(spacing: 6) { bottom }.padding(.horizontal, 28).padding(.vertical, 8).frame(maxWidth: .infinity).background(fill)
            }
        }
        .background(fill.ignoresSafeArea())
        .onGeometryChange(for: Bool.self) { $0.size.height < 700 } action: { isShort = $0 }
        .environment(\.isShort, isShort)
    }

    private var button: some View { CircleButton(symbol: symbol, label: label, fill: chip, action: close) }
}

extension EnvironmentValues {
    /// True on small iPhones and in the iPad window, where a page has little height.
    @Entry var isShort = false
}

struct Headline: View {
    let title: String
    var detail: String?
    init(_ title: String, _ detail: String? = nil) { self.title = title; self.detail = detail }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(say(title)).font(.title(33)).tight(-1).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            if let detail { Text(say(detail)).font(.text(18)).foregroundStyle(Theme.soft) }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 22)
    }
}

struct Note: View {
    var title: String?
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let title { Text(say(title)).font(.title(19, .headline)).tight(-0.3) }
            Text(say(text)).font(.text(16.5, title == nil ? .semibold : .medium))
        }
        .foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(18).background(Theme.note, in: .rect(cornerRadius: 22))
    }
}

/// "Started   Sat, Dec 12"
struct Field: View {
    let label: String, value: String
    var isSet = true
    var isStacked = false
    var body: some View {
        ViewThatFits(in: .horizontal) {
            if !isStacked { HStack { name; Spacer(minLength: 12); date } }
            VStack(alignment: .leading) { name; date }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, isStacked ? 14 : 20).padding(.vertical, isStacked ? 10 : 15)
        .background(Theme.pink, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
    private var name: some View { Text(say(label)).font(.text(17, .semibold)).foregroundStyle(Theme.soft) }
    private var date: some View { Text(say(value)).font(.text(isSet ? 20 : 17, isSet ? .bold : .medium)).foregroundStyle(isSet ? Theme.ink : Theme.soft).lineLimit(1).minimumScaleFactor(0.7) }
}

/// In one row, or one below the other in very large letters, where a row would break words in two.
struct SideBySide<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    @ViewBuilder let content: Content
    var body: some View {
        (size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())) { content }
    }
}

/// "Started   [date]", where the date opens Apple's date picker.
struct DateField: View {
    let label: String
    @Binding var day: Day
    let range: ClosedRange<Day>
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        SideBySide {
            Text(say(label)).font(.text(17, .semibold)).foregroundStyle(Theme.soft)
            if !size.isAccessibilitySize { Spacer() }
            DatePicker(say(label), selection: Binding { day.date() } set: { day = Day($0) }, in: range.lowerBound.date(hour: 0)...range.upperBound.date(hour: 23), displayedComponents: .date)
                .labelsHidden().tint(Theme.accent).environment(\.calendar, Words.calendar)
                // Apple's date button never wraps. In the two largest sizes it was wider than a small iPhone and pushed the whole page off its sides.
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.vertical, 10)
        .background(Theme.pink, in: .rect(cornerRadius: 20))
    }
}

struct Problem: View {
    let text: String?
    var body: some View {
        if let text {
            Label(say(text), systemImage: "exclamationmark.circle.fill").font(.text(16, .semibold)).foregroundStyle(Theme.danger)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A teardrop with its point on top, the shape of a marked day.
struct Drop: Shape {
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2, c = CGPoint(x: rect.midX, y: rect.midY)
        return Path { p in
            p.addArc(center: c, radius: r, startAngle: .degrees(-45), endAngle: .degrees(225), clockwise: false)
            p.addLine(to: CGPoint(x: c.x - r * 0.12, y: c.y - r * 1.29))
            p.addQuadCurve(to: CGPoint(x: c.x + r * 0.12, y: c.y - r * 1.29), control: CGPoint(x: c.x, y: c.y - r * 1.41))
            p.closeSubpath()
        }
    }
}

struct WeekdayRow: View {
    /// S M T W T F S, or 日 月 火 水 木 金 土
    private static let letters = Words.calendar.veryShortStandaloneWeekdaySymbols

    var body: some View {
        let first = Calendar.current.firstWeekday - 1, letters = Self.letters
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                Text(letters[(index + first) % 7])
                    .font(.text(13, .bold, .caption)).foregroundStyle(Theme.soft).frame(maxWidth: .infinity)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}

/// A month of days, seven across, starting on the weekday this iPhone uses.
struct MonthGrid<Cell: View>: View {
    let month: Month
    var rowHeight: CGFloat = 48
    @ViewBuilder let cell: (Day) -> Cell

    var body: some View {
        let blanks = month.blanks(firstWeekday: Calendar.current.firstWeekday)
        let squares: [Day?] = Array(repeating: nil, count: blanks) + month.days.map(Optional.some)
        // Plain rows, all of a known height. A lazy grid inside the calendar's lazy list once kept measuring forever, and the app hung.
        VStack(spacing: 0) {
            ForEach(Array(stride(from: 0, to: squares.count, by: 7)), id: \.self) { first in
                HStack(spacing: 0) {
                    ForEach(first..<(first + 7), id: \.self) { index in
                        if index < squares.count, let day = squares[index] {
                            cell(day).frame(maxWidth: .infinity).frame(height: rowHeight)
                        } else {
                            Color.clear.frame(height: rowHeight).accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
