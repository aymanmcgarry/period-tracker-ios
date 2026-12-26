import Foundation

/// The one note before the next expected period: when it comes and what it says. Its words never say what it is about.
struct ReminderNote: Equatable {
    let day: Day
    let hour: Int, minute: Int
    let text: String

    /// The moment iPhone shows it, by the clock wherever the person is then.
    var when: DateComponents {
        let p = day.parts
        return DateComponents(calendar: Calendar(identifier: .gregorian), year: p.year, month: p.month, day: p.day, hour: hour, minute: minute)
    }

    static func text(daysBefore: Int) -> String {
        switch daysBefore {
        case 1: say("One day to go.")
        case 2: say("Two days to go.")
        case 3: say("Three days to go.")
        default: say("{0} days to go.", daysBefore)
        }
    }
}

extension Saved {
    /// Nothing when it is turned off, or when its day has passed.
    func reminder(today: Day) -> ReminderNote? {
        guard settings.reminderOn, let day = estimate(today: today).reminderDay(daysBefore: settings.reminderDaysBefore) else { return nil }
        return ReminderNote(day: day, hour: settings.reminderHour, minute: settings.reminderMinute, text: ReminderNote.text(daysBefore: settings.reminderDaysBefore))
    }
}
