import SwiftUI
import WidgetKit

extension WidgetState {
    var flower: Flower {
        var flower = paid ? estimate.map { Flower($0) } ?? .plain : .plain
        flower.oneColor = oneColor
        flower.colors = petals
        return flower
    }
}

/// Which face goes where, and the color behind it.
struct DayFace: View {
    let family: WidgetFamily, state: WidgetState

    var fill: Color {
        switch family {
        case .systemMedium: Theme.pink
        case .accessoryCircular, .accessoryRectangular: .clear
        default: Theme.magenta
        }
    }

    var body: some View {
        switch family {
        case .systemMedium: MediumFace(state: state)
        case .accessoryCircular: RoundFace(state: state)
        case .accessoryRectangular: LineFace(state: state)
        default: SmallFace(state: state)
        }
    }
}

struct SmallFace: View {
    let state: WidgetState
    var body: some View {
        // The flower grows out of the bottom corner where reading starts, so Arabic gets the mirrored layout by hand.
        GeometryReader { space in
            let side = space.size.width
            state.flower.frame(width: side * 0.95, height: side * 0.95).position(x: side * (isArabic ? 0.66 : 0.34), y: space.size.height * 0.66)
            Group {
                if let day = state.day {
                    VStack(alignment: isArabic ? .leading : .trailing, spacing: 0) {
                        Text(digits(day)).font(.fixedTitle(side * 0.19)).tight(-1)
                        Text("day").font(.fixedText(side * 0.08, .semibold))
                    }
                    .privacySensitive()
                } else {
                    Text(state.line).font(.fixedText(side * 0.085, .bold)).multilineTextAlignment(isArabic ? .leading : .trailing)
                }
            }
            .foregroundStyle(.white).padding(side * 0.09).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isArabic ? .topLeading : .topTrailing)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.day.map { say("Day {0}, {1}", $0, state.line) } ?? state.line)
    }
}

struct MediumFace: View {
    let state: WidgetState
    var body: some View {
        GeometryReader { space in
            let height = space.size.height
            HStack(spacing: 4) {
                state.flower.frame(width: height * 1.03, height: height * 1.03).offset(x: height * (isArabic ? 0.05 : -0.05)).frame(width: height * 0.98)
                VStack(alignment: .leading, spacing: 3) {
                    Text(state.title).font(.fixedTitle(height * 0.155)).tight(-0.7).foregroundStyle(Theme.ink)
                    Text(state.line).font(.fixedText(height * 0.1, .semibold)).foregroundStyle(Theme.soft)
                    if let next = state.next {
                        Text(next).font(.fixedText(height * 0.1, .semibold)).foregroundStyle(Theme.soft)
                    }
                }
                .lineLimit(2).minimumScaleFactor(0.8).privacySensitive(state.day != nil)
                Spacer(minLength: 0)
            }
            .frame(height: height)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Lock Screen, one color only.
struct RoundFace: View {
    let state: WidgetState
    var body: some View {
        let length = max(1, state.estimate?.cycleLength ?? 28)
        Gauge(value: Double(min(state.day ?? 0, length)), in: 0...Double(length)) { Text("day") } currentValueLabel: { Text(state.day.map(digits) ?? "–") }
            .gaugeStyle(.accessoryCircular).privacySensitive()
            .accessibilityLabel(state.day == nil ? state.line : state.title)
    }
}

struct LineFace: View {
    let state: WidgetState
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.title).font(.headline)
            Text(state.line).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading).privacySensitive()
    }
}
