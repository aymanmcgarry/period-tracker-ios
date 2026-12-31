import Foundation

/// One calendar day with no time and no time zone, so travel and clock changes never move a logged date.
struct Day: Hashable, Comparable {
    /// Days since January 1, 1970.
    let number: Int

    init(number: Int) { self.number = number }

    init(_ year: Int, _ month: Int, _ day: Int) {
        // Counts from March so the leap day falls at the end of the counted year.
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        number = era * 146_097 + dayOfEra - 719_468
    }

    /// The day it is for the person holding the phone.
    init(_ date: Date, in timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(parts.year!, parts.month!, parts.day!)
    }

    var parts: (year: Int, month: Int, day: Int) {
        let z = number + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let dayOfEra = z - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shifted = (5 * dayOfYear + 2) / 153
        let month = shifted < 10 ? shifted + 3 : shifted - 9
        return (yearOfEra + era * 400 + (month <= 2 ? 1 : 0), month, dayOfYear - (153 * shifted + 2) / 5 + 1)
    }

    /// 1 is Sunday, 7 is Saturday, the same as `Calendar`.
    var weekday: Int { ((number + 4) % 7 + 7) % 7 + 1 }

    /// The given hour of this day, for pickers, reminders and text.
    func date(hour: Int = 12, minute: Int = 0, in timeZone: TimeZone = .current) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let p = parts
        return calendar.date(from: DateComponents(year: p.year, month: p.month, day: p.day, hour: hour, minute: minute))!
    }

    static func < (a: Day, b: Day) -> Bool { a.number < b.number }
    static func + (day: Day, days: Int) -> Day { Day(number: day.number + days) }
    static func - (day: Day, days: Int) -> Day { Day(number: day.number - days) }
    static func - (a: Day, b: Day) -> Int { a.number - b.number }
}

extension Day: Strideable {
    func distance(to other: Day) -> Int { other.number - number }
    func advanced(by days: Int) -> Day { self + days }
}

/// Written as "2026-12-24", so a saved copy can be read by a person.
extension Day: Codable, CustomStringConvertible {
    var description: String {
        let p = parts
        return String(format: "%04d-%02d-%02d", p.year, p.month, p.day)
    }

    init?(text: String) {
        let numbers = text.split(separator: "-", omittingEmptySubsequences: false).map { Int($0) }
        guard numbers.count == 3, let y = numbers[0], let m = numbers[1], let d = numbers[2],
              (1900...2200).contains(y), (1...12).contains(m), (1...31).contains(d) else { return nil }
        self.init(y, m, d)
        guard parts == (y, m, d) else { return nil } // February 30
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        guard let day = Day(text: try box.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(in: box, debugDescription: "Not a date")
        }
        self = day
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.singleValueContainer()
        try box.encode(description)
    }
}

struct Month: Hashable, Comparable {
    let year: Int
    let month: Int

    init(_ year: Int, _ month: Int) { self.year = year; self.month = month }
    init(_ day: Day) { let p = day.parts; self.init(p.year, p.month) }

    var first: Day { Day(year, month, 1) }
    var last: Day { advanced(by: 1).first - 1 }
    var days: ClosedRange<Day> { first...last }

    func advanced(by months: Int) -> Month {
        let total = year * 12 + month - 1 + months
        return Month(total / 12, total % 12 + 1)
    }

    static func < (a: Month, b: Month) -> Bool { (a.year, a.month) < (b.year, b.month) }

    /// Empty squares before the 1st, for a week that starts on `firstWeekday` (1 is Sunday).
    func blanks(firstWeekday: Int) -> Int { (first.weekday - firstWeekday + 7) % 7 }

    static func list(from: Month, through: Month) -> [Month] {
        var result: [Month] = [], month = from
        while month <= through { result.append(month); month = month.advanced(by: 1) }
        return result
    }
}
