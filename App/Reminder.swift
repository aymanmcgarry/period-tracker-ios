import UserNotifications

/// One local notification before the next expected period. Its words never say what it is about.
enum Reminder {
    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func isRefused() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    static func text(daysBefore: Int) -> String {
        switch daysBefore {
        case 1: say("One day to go.")
        case 2: say("Two days to go.")
        case 3: say("Three days to go.")
        default: say("{0} days to go.", daysBefore)
        }
    }

    static func set(day: Day?, settings: Settings) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard let day else { return }
        let content = UNMutableNotificationContent()
        content.body = text(daysBefore: settings.reminderDaysBefore)
        content.sound = .default
        let p = (day + 1).parts
        let when = DateComponents(calendar: Calendar(identifier: .gregorian), year: p.year, month: p.month, day: p.day, hour: settings.reminderHour, minute: settings.reminderMinute)
        center.add(UNNotificationRequest(identifier: "next", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
    }
}
