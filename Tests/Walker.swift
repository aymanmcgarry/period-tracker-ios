import SwiftUI
import UserNotifications
import XCTest
@testable import Cyclamen

/// Opens a page of the app inside the test itself, taps through it, and keeps what each step says, saves and looks like.
/// Much faster than a robot from outside, so it can go everywhere.
@MainActor
final class Walker {
    /// What one step left behind: every word and value on the page in front, what was saved, and the picture.
    struct Step {
        let name: String
        let lines: [String]
        let picture: UIImage
    }

    @Observable final class Place { var phase = ScenePhase.active }

    let model: AppModel
    let unlock: Unlock
    let lock = Lock()
    let place = Place()
    private(set) var steps: [Step] = []
    private let window: UIWindow
    private var reminder: UNNotificationRequest?
    /// Called after each step. False ends the walk there.
    var goesOn: (Step) -> Bool = { _ in true }
    struct Stopped: Error {}
    struct Missing: Error, CustomStringConvertible { let description: String }

    /// `look` steps show the whole page when the window is taller than any iPhone.
    init(_ arguments: String, height: CGFloat, letters: UIContentSizeCategory, dark: Bool, prepare: (AppModel) -> Void, page: (AppModel) -> AnyView) throws {
        Self.letTestsReadThePage
        UIView.setAnimationsEnabled(false)
        try Store.save(Saved())
        Demo.arguments = ["app"] + arguments.split(separator: " ").map(String.init)
        if !arguments.contains("-price") { Demo.arguments += ["-price", "$4.99"] }
        if !arguments.contains("-today") { Demo.arguments += ["-today", "2026-12-24"] }
        if !arguments.contains("-until") { Demo.arguments += ["-until", "2040-01-26"] }
        var waiting: (UNNotificationRequest?) -> Void = { _ in }
        Reminder.hand = { waiting($0) }
        model = AppModel()
        prepare(model)
        unlock = Unlock(model)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 402, height: height)
        window.windowLevel = .normal + 1
        window.layer.speed = 100
        window.traitOverrides.preferredContentSizeCategory = letters
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = UIHostingController(rootView: Root(place: place, content: page(model)).environment(model).environment(unlock).environment(lock))
        waiting = { [weak self] in self?.reminder = $0 }
        model.updateReminder()
        window.isHidden = false
        // The app does this at opening.
        let unlock = unlock
        Task { await unlock.fetchPrice() }
    }

    private struct Root: View {
        let place: Place, content: AnyView
        var body: some View { content.environment(\.scenePhase, place.phase).transaction { $0.disablesAnimations = true } }
    }

    func leave() {
        window.rootViewController?.dismiss(animated: false)
        window.rootViewController = nil
        window.isHidden = true
        window.windowScene = nil
        Demo.arguments = ["app"]
    }

    // MARK: Steps

    func look(_ name: String) async throws {
        try await settle()
        let step = Step(name: name, lines: lines(), picture: picture())
        steps.append(step)
        if !goesOn(step) { throw Stopped() }
    }

    /// Taps what VoiceOver calls `label`, and looks.
    func tap(_ label: String, _ name: String? = nil) async throws {
        // After a look nothing moves any more.
        if steps.isEmpty { try await settle() }
        if let alert = front as? UIAlertController {
            guard let action = alert.actions.first(where: { $0.title == label }) else { throw Missing(description: "No \(label) in the question \(alert.title ?? "")") }
            typealias Handler = @convention(block) (UIAlertAction) -> Void
            let handler = action.value(forKey: "handler").map { unsafeBitCast($0 as AnyObject, to: Handler.self) }
            alert.dismiss(animated: false)
            handler?(action)
        } else {
            guard try element(label).accessibilityActivate() else { throw Missing(description: "\(label) can't be tapped") }
        }
        try await look(name ?? label)
    }

    /// Picks another date or time in Apple's own button.
    func pick(_ index: Int, _ date: Date, _ name: String) async throws {
        if steps.isEmpty { try await settle() }
        let pickers = front.view.every(UIDatePicker.self)
        guard index < pickers.count else { throw Missing(description: "There are \(pickers.count) date pickers") }
        pickers[index].date = date
        pickers[index].sendActions(for: .valueChanged)
        try await look(name)
    }

    /// Apple's plus and minus.
    func turn(_ by: Double, _ name: String) async throws {
        guard let stepper = front.view.every(UIStepper.self).first else { throw Missing(description: "No plus and minus") }
        stepper.value += by
        stepper.sendActions(for: .valueChanged)
        try await look(name)
    }

    /// To the end of a page that is longer than the window.
    func end(_ name: String = "The end") async throws {
        try await settle()
        guard let page = front.view.every(UIScrollView.self).max(by: { $0.contentSize.height < $1.contentSize.height }) else { throw Missing(description: "Nothing scrolls") }
        page.setContentOffset(CGPoint(x: 0, y: max(0, page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height)), animated: false)
        try await look(name)
    }

    func more(_ label: String) async throws { try element(label).accessibilityIncrement(); try await look("\(label) up") }
    func less(_ label: String) async throws { try element(label).accessibilityDecrement(); try await look("\(label) down") }

    // MARK: Reading the page

    private var front: UIViewController {
        var front = window.rootViewController!
        while let next = front.presentedViewController, !next.isBeingDismissed { front = next }
        return front
    }

    private func element(_ label: String) throws -> NSObject {
        let all = elements(of: front.view)
        guard let found = all.first(where: { $0.accessibilityLabel == label && !$0.accessibilityTraits.contains(.notEnabled) }) else {
            throw Missing(description: "No \(label) here: \(all.compactMap(\.accessibilityLabel))")
        }
        return found
    }

    private func elements(of thing: NSObject) -> [NSObject] {
        if let view = thing as? UIView, view.isHidden { return [] }
        if thing.isAccessibilityElement { return [thing] }
        var inside = thing.accessibilityElements as? [NSObject] ?? []
        if inside.isEmpty {
            let count = thing.accessibilityElementCount()
            if count != NSNotFound, count > 0 { inside = (0..<count).compactMap { thing.accessibilityElement(at: $0) as? NSObject } }
        }
        if inside.isEmpty, let view = thing as? UIView { inside = view.subviews }
        return inside.flatMap(elements)
    }

    private func lines() -> [String] {
        var all: [String]
        if let alert = front as? UIAlertController {
            all = ["Question: \(alert.title ?? "")", alert.message ?? ""] + alert.actions.map { "Answer: \($0.title ?? "")" }
        } else {
            all = elements(of: front.view).map { element in
                let traits = element.accessibilityTraits
                let more = [element.accessibilityValue, traits.contains(.selected) ? "(on)" : nil, traits.contains(.notEnabled) ? "(off)" : nil, element.accessibilityHint.map { "(\($0))" }]
                return ([element.accessibilityLabel ?? ""] + more.compactMap { $0 }).joined(separator: " | ")
            }
        }
        all.append("Pages open: \(depth)")
        // The plan's end is kept as a moment, which is in another place on Macs in another time zone.
        var saved = model.saved
        let plan = saved.plan.map { "\($0.isOn(at: .now) ? "on" : "ended") \($0.renews)" } ?? "none"
        saved.plan = nil
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        all.append("Plan: \(plan)")
        all.append("Saved: " + ((try? encoder.encode(saved)).map { String(decoding: $0, as: UTF8.self) } ?? "?"))
        if (try? Store.load()) != model.saved { all.append("The file is not what the app shows") }
        let when = (reminder?.trigger as? UNCalendarNotificationTrigger)?.dateComponents
        all.append("Reminder: " + (reminder.map { "\($0.content.body) \(when?.month ?? 0)/\(when?.day ?? 0) \(when?.hour ?? 0):\(when?.minute ?? 0)" } ?? "none"))
        if lock.isLocked { all.append("Locked") }
        return all
    }

    private var depth: Int {
        var count = 0, front = window.rootViewController
        while let next = front?.presentedViewController { count += 1; front = next }
        return count
    }

    // MARK: Pictures

    private func picture() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
    }

    /// Waits until the page stops changing.
    private func settle() async throws {
        var last: Pixels?
        for _ in 0..<25 {
            try await Task.sleep(for: .milliseconds(60))
            let now = Pixels(picture())
            if let last, last.differences(from: now) == 0 { return }
            last = now
        }
        print("never still: \(steps.last?.name ?? "the first page")")
    }

    /// VoiceOver's words are only there when something asks for them. This is the switch Xcode's own robots use.
    private static let letTestsReadThePage: Void = {
        let root = ProcessInfo.processInfo.environment["IPHONE_SIMULATOR_ROOT"] ?? ""
        guard let library = dlopen(root + "/usr/lib/libAccessibility.dylib", RTLD_GLOBAL | RTLD_LAZY), let place = dlsym(library, "_AXSSetAutomationEnabled") else { return }
        unsafeBitCast(place, to: (@convention(c) (Int32) -> Void).self)(1)
    }()
}

private extension UIView {
    func every<T: UIView>(_ kind: T.Type) -> [T] { ((self as? T).map { [$0] } ?? []) + subviews.flatMap { $0.every(kind) } }
}

/// A picture as plain numbers, to compare with another one.
struct Pixels {
    let width: Int, height: Int, bytes: [UInt8]

    init(_ image: UIImage) {
        let picture = image.cgImage!
        width = picture.width
        height = picture.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
        self.bytes = bytes
    }

    /// How many spots clearly have another color.
    func differences(from other: Pixels) -> Int {
        guard width == other.width, height == other.height else { return .max }
        return bytes.withUnsafeBufferPointer { a in
            other.bytes.withUnsafeBufferPointer { b in
                if memcmp(a.baseAddress!, b.baseAddress!, a.count) == 0 { return 0 }
                var count = 0
                let row = width * 4
                for start in stride(from: 0, to: a.count, by: row) where memcmp(a.baseAddress! + start, b.baseAddress! + start, row) != 0 {
                    for spot in stride(from: start, to: start + row, by: 4) {
                        if abs(Int(a[spot]) - Int(b[spot])) > 24 || abs(Int(a[spot + 1]) - Int(b[spot + 1])) > 24 || abs(Int(a[spot + 2]) - Int(b[spot + 2])) > 24 { count += 1 }
                    }
                }
                return count
            }
        }
    }
}
