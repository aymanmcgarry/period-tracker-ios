import XCTest
@testable import CycleCore

final class DayTests: XCTestCase {
    func testMatchesTheSystemCalendarForTwoCenturies() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        for number in stride(from: Day(1920, 1, 1).number, to: Day(2110, 1, 1).number, by: 13) {
            let day = Day(number: number)
            let date = Date(timeIntervalSince1970: Double(number) * 86_400)
            let c = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
            XCTAssertTrue(day.parts == (c.year!, c.month!, c.day!), "\(day)")
            XCTAssertEqual(day.weekday, c.weekday)
            XCTAssertEqual(Day(c.year!, c.month!, c.day!), day)
        }
    }

    func testLeapYears() {
        XCTAssertEqual(Day(2028, 3, 1) - Day(2028, 2, 28), 2)
        XCTAssertEqual(Day(2027, 3, 1) - Day(2027, 2, 28), 1)
        XCTAssertEqual(Day(2100, 3, 1) - Day(2100, 2, 28), 1)
        XCTAssertEqual(Month(2028, 2).last, Day(2028, 2, 29))
    }

    func testTimeZones() {
        let zones = ["Pacific/Kiritimati", "Pacific/Pago_Pago", "America/Chicago", "Asia/Kolkata", "Africa/Cairo"].map { TimeZone(identifier: $0)! }
        for zone in zones {
            // Every day of a year survives a trip through a clock time, including the days clocks change.
            for offset in 0..<366 {
                let day = Day(2026, 1, 1) + offset
                XCTAssertEqual(Day(day.date(in: zone), in: zone), day)
                XCTAssertEqual(Day(day.date(hour: 9, in: zone), in: zone), day)
            }
        }
        // 11:30 at night in Chicago is still that day there.
        let late = Date(timeIntervalSince1970: Double(Day(2026, 12, 25).number) * 86_400 + 5.5 * 3600)
        XCTAssertEqual(Day(late, in: TimeZone(identifier: "America/Chicago")!), Day(2026, 12, 24))
    }

    func testText() throws {
        XCTAssertEqual(Day(2026, 2, 3).description, "2026-02-03")
        XCTAssertEqual(Day(text: "2026-02-03"), Day(2026, 2, 3))
        for bad in ["2026-02-30", "2026-13-01", "hello", "", "2026-1", "2026--1-01"] { XCTAssertNil(Day(text: bad), bad) }
    }

    func testMonths() {
        XCTAssertEqual(Month(2026, 12).advanced(by: 1), Month(2027, 1))
        XCTAssertEqual(Month(2026, 1).advanced(by: -1), Month(2025, 12))
        XCTAssertEqual(Month(2026, 12).blanks(firstWeekday: 1), 2) // December 1, 2026 is a Tuesday
        XCTAssertEqual(Month(2026, 12).blanks(firstWeekday: 2), 1)
        XCTAssertEqual(Month(2026, 11).blanks(firstWeekday: 2), 6) // November 1, 2026 is a Sunday
        XCTAssertEqual(Month.list(from: Month(2026, 11), through: Month(2027, 2)).count, 4)
    }
}
