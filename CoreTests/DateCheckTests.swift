import XCTest
@testable import CycleCore

final class DateCheckTests: XCTestCase {
    private let today = Day(2026, 12, 24)

    private func estimate(_ lengths: [Int], lastStart: Day = Day(2026, 12, 12), usual: Int? = 28, open: Bool = false) -> Estimate {
        var journal = Journal(), start = lastStart - lengths.reduce(0, +)
        journal.usualLength = usual
        for length in lengths { try! journal.save(Period(start: start, end: start + 4), today: today); start = start + length }
        try! journal.save(Period(start: start, end: open ? nil : start + 4), today: today)
        return Estimate(journal, today: today)
    }
    private var steady: Estimate { estimate([27, 29, 29, 28, 28]) }

    func testAnswers() {
        // Expected January 9 to 13.
        XCTAssertEqual(steady.check(Day(2027, 1, 10)...Day(2027, 1, 12)), .expected(Day(2027, 1, 9)...Day(2027, 1, 13)))
        XCTAssertEqual(steady.check(Day(2027, 1, 14)...Day(2027, 1, 16)), .close(Day(2027, 1, 9)...Day(2027, 1, 13)))
        XCTAssertEqual(steady.check(Day(2027, 1, 20)...Day(2027, 1, 26)), .clear)
        XCTAssertEqual(steady.check(Day(2028, 6, 1)...Day(2028, 6, 3)), .tooFar)
        XCTAssertEqual(Estimate(Journal(), today: today).check(today...today), .noDates)
    }

    func testTheRoomGrows() {
        let uneven = estimate([24, 33, 27, 35, 26])
        for count in 1..<12 {
            XCTAssertLessThanOrEqual(steady.room(count), steady.room(count + 1))
            XCTAssertLessThan(steady.room(count), uneven.room(count))
        }
        XCTAssertGreaterThan(estimate([]).room(1), steady.room(1), "one logged period is a rougher start")
    }

    func testTheNearestClearDates() {
        let trip = Day(2027, 1, 9)...Day(2027, 1, 13)
        let found = steady.clearDates(near: trip, through: Day(2027, 12, 31))
        XCTAssertEqual(found.count, 2)
        XCTAssertTrue(found[0].upperBound < trip.lowerBound && found[1].lowerBound > trip.upperBound)
        XCTAssertNotEqual(steady.check((found[0].lowerBound + 1)...(found[0].upperBound + 1)), .clear, "moved no more than needed")
        XCTAssertNotEqual(steady.check((found[1].lowerBound - 1)...(found[1].upperBound - 1)), .clear)
        // Never in the past, never past what they may see, never when nothing fits.
        XCTAssertEqual(steady.clearDates(near: trip, through: Day(2027, 1, 15)).count, 1)
        XCTAssertEqual(steady.clearDates(near: today...(today + 40), through: Day(2027, 12, 31)), [])
    }

    /// Dates called clear are played against thousands of made-up lives with the same kind of cycles. "Clear" may be wrong now and then, never often.
    func testClearIsRarelyWrong() {
        var seed: UInt64 = 7
        func random() -> Double { seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407; return Double(seed >> 33) / Double(1 << 31) }
        func length() -> Int { Int((28 + 2.5 * (-2 * log(max(random(), 1e-9))).squareRoot() * cos(2 * .pi * random())).rounded()) }
        var clear = 0, wrong = 0
        for _ in 0..<1500 {
            let e = estimate((0..<6).map { _ in max(20, length()) }, lastStart: today - 6)
            var starts = [today - 6]
            while starts.last! < today + 260 { starts.append(starts.last! + max(20, length())) }
            for offset in stride(from: 12, to: 240, by: 6) {
                let trip = (today + offset)...(today + offset + 4)
                guard e.check(trip) == .clear else { continue }
                clear += 1
                if starts.dropFirst().contains(where: { ($0...($0 + 4)).overlaps(trip) }) { wrong += 1 }
            }
        }
        XCTAssertGreaterThan(clear, 2000)
        XCTAssertLessThan(Double(wrong) / Double(clear), 0.12, "\(wrong) of \(clear)")
        print("Called clear \(clear) times, wrong \(wrong)")
    }

    func testAPeriodGoingOnNowCounts() {
        let e = estimate([28, 28, 28], lastStart: Day(2026, 12, 22), open: true)
        XCTAssertEqual(e.check(Day(2026, 12, 24)...Day(2026, 12, 25)), .expected(Day(2026, 12, 22)...Day(2026, 12, 26)))
        XCTAssertEqual(e.check(Day(2026, 12, 27)...Day(2026, 12, 28)), .close(Day(2026, 12, 22)...Day(2026, 12, 26)))
    }
}
