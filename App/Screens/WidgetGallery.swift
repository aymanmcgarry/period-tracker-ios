#if DEBUG
import SwiftUI
import WidgetKit

/// The widgets at their real sizes, for test pictures only.
struct WidgetGallery: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let state = WidgetState(model.saved, day: model.today, at: .now).tinted(Demo.tintsWidgets)
        VStack(spacing: 24) {
            home(.systemMedium, state).frame(width: 338, height: 158)
            home(.systemSmall, state).frame(width: 158, height: 158)
            HStack(spacing: 24) {
                DayFace(family: .accessoryCircular, state: state).frame(width: 72, height: 72)
                DayFace(family: .accessoryRectangular, state: state).frame(width: 160, height: 72)
            }
            .foregroundStyle(.white)
        }
        .environment(\.colorScheme, Demo.tintsWidgets ? .dark : .light)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Color(hex: 0xFF9A5C), Color(hex: 0xE0218A), Color(hex: 0x5B1BB8)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    private func home(_ family: WidgetFamily, _ state: WidgetState) -> some View {
        let face = DayFace(family: family, state: state)
        return face.background(Demo.tintsWidgets ? Theme.wine : face.fill).clipShape(.rect(cornerRadius: 24))
    }
}
#endif
