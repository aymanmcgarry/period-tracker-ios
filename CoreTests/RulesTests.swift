import XCTest
@testable import CycleCore

final class RulesTests: XCTestCase {
    let today = Day(2026, 12, 24)

    /// Periods given as (start, days). The newest comes last.
    func journal(_ periods: [(Day, Int)], usual: Int? = nil) -> Journal {
        var journal = Journal()
        journal.usualLength = usual
        for (start, days) in periods { try! journal.save(Period(start: start, end: start + days - 1), today: Day(2030, 1, 1)) }
        return journal
    }

    func cycles(_ lengths: [Int], lastStart: Day, days: Int = 5) -> Journal {
        var start = lastStart - lengths.reduce(0, +), list = [(start, days)]
        for length in lengths { start = start + length; list.append((start, days)) }
        return journal(list)
    }

    // MARK: Estimates

    func testTheExampleInTheDesign() {
        let e = Estimate(journal([(Day(2026, 12, 12), 5)]), today: today)
        XCTAssertEqual(e.cycleDay, 13)
        XCTAssertEqual(e.nextPeriod, Day(2027, 1, 9))
        XCTAssertEqual(e.fertileWindow, Day(2026, 12, 22)...Day(2026, 12, 27))
        XCTAssertEqual(e.moment, .fertile)
        XCTAssertEqual(e.freeThrough, Month(2027, 1))
    }

    func testTheTypedLengthIsUsedUntilTwoPeriodsAreLogged() {
        XCTAssertEqual(Estimate(journal([(Day(2026, 12, 12), 5)], usual: 33), today: today).cycleLength, 33)
        XCTAssertEqual(Estimate(journal([(Day(2026, 11, 14), 5), (Day(2026, 12, 12), 5)], usual: 33), today: today).cycleLength, 28)
    }

    func testOnlyTheLastSixCyclesCount() {
        let e = Estimate(cycles([40, 40, 28, 28, 28, 28, 28, 28], lastStart: Day(2026, 12, 12)), today: today)
        XCTAssertEqual(e.average, 28)
    }

    func testShortAndLongCycles() {
        let short = Estimate(cycles([21, 21, 21], lastStart: Day(2026, 12, 12)), today: today)
        XCTAssertEqual(short.nextPeriod, Day(2027, 1, 2))
        XCTAssertEqual(short.fertileWindow, Day(2026, 12, 15)...Day(2026, 12, 20))
        let long = Estimate(cycles([40, 40, 40], lastStart: Day(2026, 12, 12)), today: today)
        XCTAssertEqual(long.nextPeriod, Day(2027, 1, 21))
        XCTAssertEqual(long.moment, .beforeWindow(days: 10))
    }

    func testTheWindowWidensWhenCyclesVary() {
        func days(_ lengths: [Int]) -> Int { let w = Estimate(cycles(lengths, lastStart: Day(2026, 12, 12)), today: today).fertileWindow!; return w.upperBound - w.lowerBound + 1 }
        XCTAssertEqual(days([28, 28, 28]), 6)
        XCTAssertEqual(days([27, 29, 28]), 6)
        XCTAssertEqual(days([26, 30, 28]), 8)
        XCTAssertEqual(days([24, 32, 28]), 12)
        XCTAssertEqual(days([20, 40, 30]), 16) // never more than 5 extra on each side
    }

    func testAMissedPeriodIsLeftOutAndAskedAbout() {
        var j = cycles([28, 28, 56, 28], lastStart: Day(2026, 12, 12))
        var e = Estimate(j, today: today)
        XCTAssertEqual(e.suspectedGaps.map(\.length), [56])
        XCTAssertEqual(e.average, 28)
        j.confirmedGaps.insert(e.suspectedGaps[0].nextStart)
        e = Estimate(j, today: today)
        XCTAssertTrue(e.suspectedGaps.isEmpty)
        XCTAssertEqual(e.average, 35)
    }

    func testReallyLongCyclesAreNotCalledMissed() {
        XCTAssertTrue(Estimate(cycles([50, 52, 48], lastStart: Day(2026, 12, 12)), today: today).suspectedGaps.isEmpty)
    }

    func testBleedingTwoWeeksLaterIsNotACycle() {
        XCTAssertEqual(Estimate(cycles([28, 12, 28], lastStart: Day(2026, 12, 12)), today: today).average, 28)
    }

    func testEveryMomentOfACycle() {
        let j = journal([(Day(2026, 12, 12), 5)])
        func at(_ d: Day) -> Estimate.Moment { Estimate(j, today: d).moment }
        XCTAssertEqual(Estimate(Journal(), today: today).moment, .nothingLogged)
        XCTAssertEqual(at(Day(2026, 12, 16)), .period(day: 5))
        XCTAssertEqual(at(Day(2026, 12, 17)), .beforeWindow(days: 5))
        XCTAssertEqual(at(Day(2026, 12, 22)), .fertile)
        XCTAssertEqual(at(Day(2026, 12, 27)), .fertile)
        XCTAssertEqual(at(Day(2026, 12, 28)), .waiting(days: 12))
        XCTAssertEqual(at(Day(2027, 1, 9)), .due)
        XCTAssertEqual(at(Day(2027, 1, 12)), .late(days: 3))
        XCTAssertEqual(at(Day(2027, 3, 20)), .longAgo)
        var hidden = j
        hidden.showsFertileWindow = false
        XCTAssertEqual(Estimate(hidden, today: today).moment, .waiting(days: 16))
        XCTAssertFalse(Estimate(hidden, today: today).marks(in: Month(2026, 12).days).values.contains(.fertile))
    }

    func testAnOpenPeriod() throws {
        var j = Journal()
        try j.save(Period(start: Day(2026, 12, 22)), today: today)
        XCTAssertEqual(Estimate(j, today: today).moment, .period(day: 3))
        XCTAssertEqual(Estimate(j, today: Day(2027, 1, 4)).moment, .period(day: 14))
        XCTAssertEqual(Estimate(j, today: Day(2027, 1, 5)).moment, .endForgotten)
    }

    func testAOneDayPeriod() {
        let e = Estimate(journal([(Day(2026, 12, 12), 1)]), today: Day(2026, 12, 12))
        XCTAssertEqual(e.periodDays, 1)
        XCTAssertEqual(e.moment, .period(day: 1))
        XCTAssertEqual(e.marks(in: Month(2027, 1).days).filter { $0.value == .expected }.map(\.key), [Day(2027, 1, 9)])
    }

    func testTwelveMonthsAheadDoNotDrift() {
        let e = Estimate(cycles([28, 29, 28, 29], lastStart: Day(2026, 12, 12)), today: today)
        XCTAssertEqual(e.average, 28.5)
        let starts = e.ahead(through: Day(2027, 12, 31)).map(\.period.lowerBound)
        XCTAssertEqual(starts[1], Day(2026, 12, 12) + 57)
        XCTAssertEqual(starts[11], Day(2026, 12, 12) + 342)
        XCTAssertTrue(starts.allSatisfy { $0 <= Day(2028, 1, 31) })
    }

    func testALatePeriodMovesEverythingAfterIt() {
        let e = Estimate(journal([(Day(2026, 12, 12), 5)]), today: Day(2027, 1, 12))
        let ahead = e.ahead(through: Day(2027, 2, 28))
        XCTAssertEqual(e.nextPeriod, Day(2027, 1, 9))
        XCTAssertEqual(ahead[0].period.lowerBound, Day(2027, 1, 12))
        XCTAssertEqual(ahead[0].fertile, Day(2026, 12, 22)...Day(2026, 12, 27))
        XCTAssertEqual(ahead[1].period.lowerBound, Day(2027, 2, 9))
    }

    func testReminder() {
        let e = Estimate(journal([(Day(2026, 12, 12), 5)]), today: today)
        XCTAssertEqual(e.reminderDay(daysBefore: 2), Day(2027, 1, 7))
        XCTAssertNil(Estimate(e.journal, today: Day(2027, 1, 8)).reminderDay(daysBefore: 2))
    }

    // MARK: Logging

    func testImpossiblePeriodsAreRefused() throws {
        var j = journal([(Day(2026, 12, 12), 5)])
        let existing = j.periods[0]
        XCTAssertEqual(j.problem(with: Period(start: today + 1), today: today), .inTheFuture)
        XCTAssertEqual(j.problem(with: Period(start: today - 1, end: today + 1), today: today), .inTheFuture)
        XCTAssertEqual(j.problem(with: Period(start: today, end: today - 1), today: today), .endBeforeStart)
        XCTAssertEqual(j.problem(with: Period(start: Day(2026, 9, 1), end: Day(2026, 10, 15)), today: today), .tooLong)
        XCTAssertEqual(j.problem(with: Period(start: Day(2026, 12, 10), end: Day(2026, 12, 13)), today: today), .overlaps(existing))
        XCTAssertEqual(j.problem(with: Period(start: Day(2026, 12, 17), end: Day(2026, 12, 18)), today: today), .overlaps(existing), "touching")
        XCTAssertEqual(j.problem(with: Period(start: Day(2026, 11, 1)), today: today), .overlaps(existing), "an open period must be the newest")
        XCTAssertNil(j.problem(with: Period(start: Day(2026, 12, 11), end: Day(2026, 12, 15)), replacing: existing, today: today))
        try j.save(Period(start: today), today: today)
        XCTAssertEqual(j.problem(with: Period(start: today - 2, end: today - 1), today: today), .stillGoing(Period(start: today)))
        XCTAssertNil(j.problem(with: Period(start: Day(2026, 11, 14), end: Day(2026, 11, 18)), today: today))
        XCTAssertNil(j.problem(with: Period(start: today, end: today), replacing: Period(start: today), today: today))
    }

    func testDeleting() throws {
        var j = journal([(Day(2026, 11, 14), 5), (Day(2026, 12, 12), 5)])
        j.delete(j.periods[0])
        XCTAssertEqual(j.periods.map(\.start), [Day(2026, 12, 12)])
    }

    func testSingleDaysBecomePeriods() {
        let days = [Day(2026, 11, 1), Day(2026, 11, 2), Day(2026, 11, 4), Day(2026, 11, 4), Day(2026, 11, 20), Day(2026, 12, 22), Day(2026, 12, 23)]
        XCTAssertEqual(Journal.periods(fromDays: days, today: today), [
            Period(start: Day(2026, 11, 1), end: Day(2026, 11, 4)),
            Period(start: Day(2026, 11, 20), end: Day(2026, 11, 20)),
            Period(start: Day(2026, 12, 22)),
        ])
    }

    func testMergingSkipsWhatIsAlreadyThere() {
        var j = journal([(Day(2026, 12, 12), 5)])
        let added = j.merge([Period(start: Day(2026, 12, 13), end: Day(2026, 12, 15)), Period(start: Day(2026, 11, 14), end: Day(2026, 11, 18))], today: today)
        XCTAssertEqual(added, 1)
        XCTAssertEqual(j.periods.count, 2)
    }

    func testSavedCopyComesBackTheSame() throws {
        var j = journal([(Day(2026, 11, 14), 5), (Day(2026, 12, 12), 5)], usual: 30)
        j.showsFertileWindow = false
        j.confirmedGaps = [Day(2026, 12, 12)]
        try j.save(Period(start: today), today: today)
        let data = try SavedCopy.write(j)
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"2026-11-14\""))
        XCTAssertEqual(try SavedCopy.read(data), j)
        XCTAssertThrowsError(try SavedCopy.read(Data("{}".utf8)))
    }

    // MARK: How was today?

    func testNotesAreKeptChangedAndRemoved() {
        var j = journal([(Day(2026, 12, 12), 5)])
        j.save(DayNote(day: Day(2026, 12, 14), flow: .heavy, symptoms: [.cramps, .tired]))
        j.save(DayNote(day: Day(2026, 12, 12), flow: .light))
        XCTAssertEqual(j.notes?.map(\.day), [Day(2026, 12, 12), Day(2026, 12, 14)])
        j.save(DayNote(day: Day(2026, 12, 14), symptoms: [.cramps]))
        XCTAssertEqual(j.note(on: Day(2026, 12, 14)), DayNote(day: Day(2026, 12, 14), symptoms: [.cramps]))
        j.save(DayNote(day: Day(2026, 12, 14)))
        j.save(DayNote(day: Day(2026, 12, 12)))
        XCTAssertNil(j.notes, "an empty note leaves nothing behind")
    }

    func testNotesTravelInASavedCopy() throws {
        var j = journal([(Day(2026, 12, 12), 5)])
        j.save(DayNote(day: Day(2026, 12, 13), flow: .medium, symptoms: [.headache, .lowMood]))
        XCTAssertEqual(try SavedCopy.read(SavedCopy.write(j)), j)

        // What is already on this iPhone wins, and nothing from the future gets in.
        var here = Journal()
        here.save(DayNote(day: Day(2026, 12, 13), symptoms: [.bloating]))
        XCTAssertEqual(here.merge(j.notes! + [DayNote(day: today - 1, symptoms: [.tired]), DayNote(day: today + 1, symptoms: [.tired])], today: today), 1)
        XCTAssertEqual(here.note(on: Day(2026, 12, 13))?.symptoms, [.bloating])
    }

    func testCopiesWithoutNotesOrFromANewerVersionOpen() throws {
        let old = #"{"app":"Cyclamen","version":1,"journal":{"periods":[],"showsFertileWindow":true,"confirmedGaps":[]}}"#
        XCTAssertNil(try SavedCopy.read(Data(old.utf8)).notes)
        let newer = #"{"app":"Cyclamen","version":2,"journal":{"periods":[],"showsFertileWindow":true,"confirmedGaps":[],"notes":[{"day":"2026-12-13","flow":"flood","symptoms":["cramps","hiccups"]}]}}"#
        XCTAssertEqual(try SavedCopy.read(Data(newer.utf8)).notes, [DayNote(day: Day(2026, 12, 13), symptoms: [.cramps])])
    }

    func testNotesNeverChangeAnEstimate() {
        let plain = journal([(Day(2026, 11, 14), 5), (Day(2026, 12, 12), 5)])
        var noted = plain
        for back in 0..<30 { noted.save(DayNote(day: today - back, flow: .heavy, symptoms: Set(DayNote.Symptom.allCases))) }
        let a = Estimate(plain, today: today), b = Estimate(noted, today: today)
        XCTAssertEqual(a.nextPeriod, b.nextPeriod)
        XCTAssertEqual(a.marks(in: (today - 60)...(today + 60)), b.marks(in: (today - 60)...(today + 60)))
        XCTAssertEqual(noted.counts(from: today - 4).flow.map(\.1), [5])
        XCTAssertTrue(plain.counts(from: today - 4).symptoms.isEmpty)
    }

    // MARK: Odd days

    func testYearEndsAndLeapDays() {
        XCTAssertEqual(Estimate(journal([(Day(2027, 12, 20), 5)]), today: Day(2028, 1, 1)).nextPeriod, Day(2028, 1, 17))
        XCTAssertEqual(Estimate(journal([(Day(2028, 2, 10), 5)]), today: Day(2028, 2, 29)).nextPeriod, Day(2028, 3, 9))
        XCTAssertEqual(Estimate(journal([(Day(2028, 2, 10), 5)]), today: Day(2028, 2, 29)).cycleDay, 20)
        XCTAssertEqual(Estimate(journal([(Day(2027, 2, 10), 5)]), today: Day(2027, 3, 1)).nextPeriod, Day(2027, 3, 10))
    }

    /// Flying west can turn the phone's date back a day, even to before a period that was just logged.
    func testTheDateGoingBackADayBreaksNothing() {
        let log = journal([(Day(2026, 11, 14), 5), (today, 1)])
        let e = Estimate(log, today: today - 1)
        XCTAssertEqual(e.nextPeriod, today + 40)
        XCTAssertEqual(e.marks(in: (today - 60)...(today + 60))[today], .logged)
        _ = e.moment; _ = e.reminderDay(daysBefore: 2); _ = e.ahead(through: today + 365)
    }

    func testFortyYearsAreQuick() {
        var log = Journal()
        for count in (0..<520).reversed() { try! log.save(Period(start: today - 12 - 28 * count, end: today - 8 - 28 * count), today: today) }
        let before = Date()
        let e = Estimate(log, today: today)
        let marks = e.marks(in: log.periods[0].start...(today + 365))
        XCTAssertEqual(marks.values.filter { $0 == .logged }.count, 520 * 5)
        XCTAssertLessThan(Date().timeIntervalSince(before), 0.5)
    }
}
