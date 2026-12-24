import UserNotifications

/// One local notification before the next expected period. Its words never say what it is about.
enum Reminder {
    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func text(daysBefore: Int) -> String {
        switch daysBefore {
        case 1: "One day to go."
        case 2: "Two days to go."
        case 3: "Three days to go."
        default: "\(daysBefore) days to go."
        }
    }

    static func set(day: Day?, settings: Settings) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard let day else { return }
        let content = UNMutableNotificationContent()
        content.body = text(daysBefore: settings.reminderDaysBefore)
        content.sound = .default
        let p = day.parts
        let when = DateComponents(year: p.year, month: p.month, day: p.day, hour: settings.reminderHour, minute: settings.reminderMinute)
        center.add(UNNotificationRequest(identifier: "next", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
    }
}
