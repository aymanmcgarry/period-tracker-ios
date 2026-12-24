import SwiftUI

@main
struct CyclamenApp: App {
    @State private var model: AppModel
    @State private var purchases: Purchases
    @State private var lock = Lock()

    init() {
        let model = AppModel()
        _model = State(initialValue: model)
        _purchases = State(initialValue: Purchases(model: model))
    }

    var body: some Scene {
        WindowGroup {
            RootView().environment(model).environment(purchases).environment(lock)
                .task { await purchases.watch() }
        }
    }
}
