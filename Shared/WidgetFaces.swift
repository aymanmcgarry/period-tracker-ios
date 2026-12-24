import SwiftUI

/// What the widgets draw. They sit where anyone can see them, so they never say what is being counted.
struct WidgetState {
    var estimate: Estimate?
    var paid = false
    var petals = PetalColor.cyclamen
    var oneColor = false

    static let sample: WidgetState = {
        var journal = Journal()
        try? journal.save(Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16)), today: Day(2026, 12, 24))
        return WidgetState(estimate: Estimate(journal, today: Day(2026, 12, 24)), paid: true)
    }()

    var day: Int? { paid && estimate?.moment != .longAgo ? estimate?.cycleDay : nil }
    var flower: Flower {
        var flower = paid ? estimate.map { Flower($0) } ?? .plain : .plain
        flower.oneColor = oneColor
        flower.colors = petals
        return flower
    }
    /// Widgets never sell anything. Tapping one without a plan explains it inside the app.
    var line: String { paid ? estimate.map(Words.quiet) ?? say("Open the app") : say("Open the app") }
    var link: URL? { paid ? nil : URL(string: "cyclamen://widgets") }
}

struct SmallFace: View {
    let state: WidgetState
    var body: some View {
        GeometryReader { space in
            let side = space.size.width
            state.flower.frame(width: side * 0.95, height: side * 0.95).position(x: side * 0.34, y: space.size.height * 0.66)
            Group {
                if let day = state.day {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(day)").font(.custom("EpilogueRoman-Bold", fixedSize: side * 0.19)).tracking(-1)
                        Text("day").font(.custom("HankenGrotesk-SemiBold", fixedSize: side * 0.08))
                    }
                    .privacySensitive()
                } else {
                    Text(state.line).font(.custom("HankenGrotesk-Bold", fixedSize: side * 0.085)).multilineTextAlignment(.trailing)
                }
            }
            .foregroundStyle(.white).padding(side * 0.09).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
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
                state.flower.frame(width: height * 1.03, height: height * 1.03).offset(x: -height * 0.05).frame(width: height * 0.98)
                VStack(alignment: .leading, spacing: 3) {
                    Text(state.day.map { say("Day {0}", $0) } ?? "Cyclamen").font(.custom("EpilogueRoman-Bold", fixedSize: height * 0.155)).tracking(-0.7).foregroundStyle(Theme.ink)
                    Text(state.line).font(.custom("HankenGrotesk-SemiBold", fixedSize: height * 0.1)).foregroundStyle(Theme.soft)
                    if state.day != nil, let next = state.estimate?.nextPeriod {
                        Text(say("about {0}", Words.long(next))).font(.custom("HankenGrotesk-SemiBold", fixedSize: height * 0.1)).foregroundStyle(Theme.soft)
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
        Gauge(value: Double(min(state.day ?? 0, length)), in: 0...Double(length)) { Text("day") } currentValueLabel: { Text(state.day.map(String.init) ?? "–") }
            .gaugeStyle(.accessoryCircular).privacySensitive()
            .accessibilityLabel(state.day.map { say("Day {0}", $0) } ?? state.line)
    }
}

struct LineFace: View {
    let state: WidgetState
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.day.map { say("Day {0}", $0) } ?? "Cyclamen").font(.headline)
            Text(state.line).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading).privacySensitive()
    }
}
