#if DEBUG
import SwiftUI

/// The widgets at their real sizes, for test pictures only.
struct WidgetGallery: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let state: WidgetState = {
            var state = WidgetState(model.saved, day: model.today, at: .now)
            state.oneColor = Demo.tintsWidgets
            return state
        }()
        VStack(spacing: 24) {
            MediumFace(state: state).frame(width: 338, height: 158).background(Demo.tintsWidgets ? Theme.wine : Theme.pink).clipShape(.rect(cornerRadius: 24))
            SmallFace(state: state).frame(width: 158, height: 158).background(Demo.tintsWidgets ? Theme.wine : Theme.magenta).clipShape(.rect(cornerRadius: 24))
            HStack(spacing: 24) { RoundFace(state: state).frame(width: 72, height: 72); LineFace(state: state).frame(width: 160, height: 72) }
                .foregroundStyle(.white)
        }
        .environment(\.colorScheme, Demo.tintsWidgets ? .dark : .light)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Color(hex: 0xFF9A5C), Color(hex: 0xE0218A), Color(hex: 0x5B1BB8)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}
#endif
