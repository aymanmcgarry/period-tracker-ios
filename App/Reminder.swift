import UserNotifications

/// Hands the one local notification to iPhone. `ReminderNote` decides when it comes and what it says.
@MainActor
enum Reminder {
    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isRefused() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    static func request(_ note: ReminderNote) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.body = note.text
        content.sound = .default
        return UNNotificationRequest(identifier: "next", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: note.when, repeats: false))
    }

    /// Replaces what is waiting. Tests put their own here, because iPhone takes none before the person has said yes.
    static var hand: (UNNotificationRequest?) -> Void = { request in
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        if let request { center.add(request) }
    }

    static func set(_ note: ReminderNote?) { hand(note.map { request($0) }) }
}
