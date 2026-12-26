import SwiftUI

@main
struct CyclamenApp: App {
    @State private var model: AppModel
    @State private var unlock: Unlock
    @State private var lock = Lock()

    init() {
        let model = AppModel()
        _model = State(initialValue: model)
        _unlock = State(initialValue: Unlock(model))
    }

    var body: some Scene {
        WindowGroup {
            RootView().environment(model).environment(unlock).environment(lock)
                .onAppear { unlock.start() }
                // The plan may have been renewed, cancelled or stopped while the app was closed.
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in Task { await unlock.check() } }
        }
    }
}
