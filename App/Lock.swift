import LocalAuthentication
import SwiftUI

/// Face ID, Touch ID or the iPhone passcode. The lock sits in its own window, so it also covers open sheets.
@MainActor @Observable
final class Lock {
    private(set) var isLocked = false
    private(set) var asking = false
    @ObservationIgnored private var window: UIWindow?
    /// Asks by itself only once after each lock, so cancelling Face ID doesn't bring it straight back.
    @ObservationIgnored private var asksByItself = false

    static var name: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return switch context.biometryType { case .faceID: "Face ID"; case .touchID: "Touch ID"; default: "passcode" }
    }

    func check() async -> Bool {
        #if DEBUG
        if Demo.unlocksByItself { return true }
        if Demo.staysLocked { return false }
        #endif
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else { return false }
        return (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: say("Open your dates"))) ?? false
    }

    func lock() { isLocked = true; asksByItself = true; showWindow(true) }

    func unlockIfJustOpened() async {
        guard asksByItself else { return }
        asksByItself = false
        await unlock()
    }

    func unlock() async {
        guard isLocked, !asking else { return }
        asking = true
        defer { asking = false }
        if await check() { isLocked = false; showWindow(false) }
    }

    /// Hides the screen in the app switcher.
    func cover(_ on: Bool) { if !isLocked { showWindow(on) } }

    private func showWindow(_ on: Bool) {
        guard on else { window?.isHidden = true; window = nil; return }
        guard window == nil, let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let new = UIWindow(windowScene: scene)
        new.windowLevel = .alert + 1
        new.rootViewController = UIHostingController(rootView: LockView().environment(self))
        new.isHidden = false
        window = new
    }
}

struct LockView: View {
    @Environment(Lock.self) private var lock

    var body: some View {
        ZStack {
            Theme.magenta.ignoresSafeArea()
            GeometryReader { space in
                let side = space.size.width * 1.48
                Flower.plain.frame(width: side, height: side).position(x: space.size.width / 2, y: space.size.height * 0.48)
                Image(systemName: Lock.name == "Touch ID" ? "touchid" : Lock.name == "Face ID" ? "faceid" : "lock")
                    .font(.system(size: 42)).foregroundStyle(.white)
                    .position(x: space.size.width / 2, y: space.size.height * 0.48)
                    .accessibilityHidden(true)
            }
            VStack {
                Text("Locked").font(.title(31)).foregroundStyle(.white).padding(.top, 16)
                Spacer()
                if lock.isLocked {
                    Button(say("Unlock with {0}", say(Lock.name))) { Task { await lock.unlock() } }.buttonStyle(BigButton(.white, Theme.magenta))
                }
            }
            .padding(.horizontal, 28).padding(.bottom, 28)
        }
    }
}
