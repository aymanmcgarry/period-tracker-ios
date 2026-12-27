import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    let state: WidgetState
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, state: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(context.isPreview ? Entry(date: .now, state: .sample) : entries()[0])
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: entries(), policy: .atEnd))
    }

    private func entries() -> [Entry] { WidgetState.twoWeeks(try? Store.load(), from: .now).map { Entry(date: $0.date, state: $0.state) } }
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
        let face = DayFace(family: family, state: state.tinted(mode != .fullColor))
        face.containerBackground(face.fill, for: .widget)
    }
}

@main
struct CyclamenWidgets: WidgetBundle {
    var body: some Widget { DayWidget() }
}
