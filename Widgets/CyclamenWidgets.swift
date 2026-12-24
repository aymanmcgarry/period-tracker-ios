import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    let state: WidgetState
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, state: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(context.isPreview ? Entry(date: .now, state: .sample) : entry(for: Day(.now), at: .now))
    }

    /// One entry a day for two weeks. The app refreshes them whenever a date changes.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let today = Day(.now)
        let entries = (0..<14).map { entry(for: today + $0, at: $0 == 0 ? .now : (today + $0).date(hour: 0)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(for day: Day, at date: Date) -> Entry {
        guard let saved = try? Store.load() else { return Entry(date: date, state: WidgetState()) }
        return Entry(date: date, state: WidgetState(estimate: saved.journal.periods.isEmpty ? nil : Estimate(saved.journal, today: day),
                                                    paid: saved.isPaid(at: date), petals: saved.petals(on: day, at: date)))
    }
}

struct DayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "day", provider: Provider()) { DayWidgetView(state: $0.state).widgetURL($0.state.link) }
            .configurationDisplayName("Day")
            .description("Your day and how many are left.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
            .contentMarginsDisabled()
    }
}

private struct DayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    let state: WidgetState

    var body: some View {
        let state = WidgetState(estimate: state.estimate, paid: state.paid, petals: state.petals, oneColor: mode != .fullColor)
        switch family {
        case .systemMedium: MediumFace(state: state).containerBackground(Theme.pink, for: .widget)
        case .accessoryCircular: RoundFace(state: state).containerBackground(.clear, for: .widget)
        case .accessoryRectangular: LineFace(state: state).containerBackground(.clear, for: .widget)
        default: SmallFace(state: state).containerBackground(Theme.magenta, for: .widget)
        }
    }
}

@main
struct CyclamenWidgets: WidgetBundle {
    var body: some Widget { DayWidget() }
}
