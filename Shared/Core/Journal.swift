import Foundation

struct Period: Codable, Hashable, Identifiable {
    var start: Day
    /// Empty while the period is still going.
    var end: Day?

    var id: Day { start }
    var length: Int? { end.map { $0 - start + 1 } }
}

/// Everything the person typed in. Nothing here is an estimate.
struct Journal: Codable, Equatable {
    private(set) var periods: [Period] = []
    /// The length they gave at setup. Empty means "I'm not sure".
    var usualLength: Int?
    var showsFertileWindow = true
    /// Starts of periods that really did come after a very long gap, so nothing was missed.
    var confirmedGaps: Set<Day> = []
    /// "How was today?", oldest first. Never in Apple Health, widgets or reminders.
    var notes: [DayNote]?

    static let longestPeriod = 30

    enum Problem: Error, Equatable {
        case inTheFuture, endBeforeStart, tooLong
        case overlaps(Period)
        case stillGoing(Period)
    }

    var last: Period? { periods.last }

    func period(on day: Day, today: Day) -> Period? { periods.first { days(of: $0, today: today).contains(day) } }

    /// The days a period covers so far. One left open stops counting after two weeks.
    func days(of period: Period, today: Day) -> ClosedRange<Day> {
        period.start...(period.end ?? max(period.start, min(today, period.start + Estimate.openPeriodDays - 1)))
    }

    /// Adds a period, or changes `old` into `new`.
    mutating func save(_ new: Period, replacing old: Period? = nil, today: Day) throws {
        if let problem = problem(with: new, replacing: old, today: today) { throw problem }
        periods.removeAll { $0 == old }
        periods.append(new)
        periods.sort { $0.start < $1.start }
    }

    mutating func delete(_ period: Period) {
        periods.removeAll { $0 == period }
        confirmedGaps.remove(period.start)
    }

    func problem(with new: Period, replacing old: Period? = nil, today: Day) -> Problem? {
        guard new.start <= today, new.end ?? new.start <= today else { return .inTheFuture }
        if let end = new.end {
            guard end >= new.start else { return .endBeforeStart }
            guard end - new.start < Self.longestPeriod else { return .tooLong }
        }
        for other in periods where other != old {
            if let end = other.end {
                // An open period must be the newest one.
                let newEnd = new.end ?? today
                if new.start <= end + 1 && other.start <= newEnd + 1 { return .overlaps(other) }
                if new.end == nil && other.start > new.start { return .overlaps(other) }
            } else if new.end.map({ $0 + 1 >= other.start }) ?? true {
                return .stillGoing(other)
            }
        }
        return nil
    }

    /// Adds the periods that don't clash with what is already here, and says how many went in.
    mutating func merge(_ others: [Period], today: Day) -> Int {
        others.sorted { $0.start < $1.start }.reduce(0) { count, period in
            (try? save(period, today: today)) == nil ? count : count + 1
        }
    }

    /// Turns single bleeding days into periods. One skipped day in the middle still counts as the same period.
    static func periods(fromDays days: some Sequence<Day>, today: Day) -> [Period] {
        var result: [Period] = []
        for day in Set(days).sorted() where day <= today {
            if let end = result.last?.end, day - end <= 2 {
                result[result.count - 1].end = day
            } else {
                result.append(Period(start: day, end: day))
            }
        }
        // Bleeding up to yesterday or today may not be over.
        if let end = result.last?.end, today - end <= 1 { result[result.count - 1].end = nil }
        return result
    }
}

/// The file behind "Save a copy".
struct SavedCopy: Codable {
    var app = "Cyclamen"
    var version = 1
    var journal: Journal

    static func write(_ journal: Journal) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(SavedCopy(journal: journal))
    }

    static func read(_ data: Data) throws -> Journal { try JSONDecoder().decode(SavedCopy.self, from: data).journal }
}
