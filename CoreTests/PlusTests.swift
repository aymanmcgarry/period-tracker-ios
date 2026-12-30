import XCTest
@testable import CycleCore

final class PlusTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let day: TimeInterval = 86_400

    private func read(_ status: Plan.Status, expires: TimeInterval, refunded: Bool = false, grace: TimeInterval? = nil, renews: Bool = true) -> Plan? {
        Plan.read(expires: now + expires * day, refunded: refunded, status: status, graceEnds: grace.map { now + $0 * day }, renews: renews, now: now)
    }

    /// "Manage subscription": Apple's sheet first, and the browser only when the sheet never came.
    func testManagingThePlan() {
        var page = PlanPage()
        XCTAssertEqual(page.press(at: now), .sheet)
        XCTAssertEqual(page.press(at: now + 0.3), .nothing, "a quick double tap stays in the app")
        XCTAssertEqual(page.press(at: now + 3), .nothing)
        XCTAssertEqual(page.press(at: now + 3.1), .browser)
        XCTAssertEqual(page.press(at: now + 20), .sheet, "back from the browser")
        page.closed(at: now + 21)
        XCTAssertEqual(page.press(at: now + 30), .sheet, "open, close, open again")
        page.closed(at: now + 30.9)
        XCTAssertEqual(page.press(at: now + 40), .browser, "gone at once, so nobody saw it")
        XCTAssertEqual(page.press(at: now + 50), .sheet)
        XCTAssertEqual(page.press(at: now - 500), .sheet, "the clock was set back")
    }

    func testAnActivePlan() {
        XCTAssertEqual(read(.active, expires: 20), Plan(until: now + 20 * day))
        XCTAssertEqual(read(.active, expires: -1)?.isOn(at: now), true, "renewed, but the new date hasn't arrived")
    }

    func testCancelledStaysOnUntilTheEnd() {
        let plan = read(.active, expires: 9, renews: false)!
        XCTAssertFalse(plan.renews)
        XCTAssertTrue(plan.isOn(at: now + 8 * day))
        XCTAssertFalse(plan.isOn(at: now + 10 * day), "a cancelled plan gets no extra days")
        XCTAssertNil(read(.expired, expires: -0.1, renews: false))
    }

    /// Three days more for a renewal the phone hasn't heard about, and not a minute for a plan that was cancelled.
    func testTheMomentAPlanEnds() {
        let renews = Plan(until: now), cancelled = Plan(until: now, renews: false)
        XCTAssertTrue(renews.isOn(at: now + 3 * day - 1))
        XCTAssertFalse(renews.isOn(at: now + 3 * day))
        XCTAssertTrue(cancelled.isOn(at: now - 1))
        XCTAssertFalse(cancelled.isOn(at: now))
    }

    func testAFailedCard() {
        let plan = read(.grace, expires: -1, grace: 15)!
        XCTAssertTrue(plan.paymentProblem && plan.isOn(at: now + 14 * day))
        XCTAssertNil(read(.retrying, expires: -1), "no grace left, so back to free")
    }

    func testARefundEndsItAtOnce() {
        for status in [Plan.Status.active, .grace, .unknown] { XCTAssertNil(read(status, expires: 20, refunded: true, grace: 20)) }
    }

    func testAParentSaidNo() { XCTAssertNil(read(.refused, expires: 30)) }

    func testOffline() {
        XCTAssertEqual(read(.unknown, expires: 5)?.isOn(at: now), true)
        XCTAssertEqual(read(.unknown, expires: -2)?.isOn(at: now), true, "it probably renewed")
        XCTAssertNil(read(.unknown, expires: -4))
    }

    // MARK: The EU version

    func testOnlyAppStoresUnderEURulesHideTheFertileWindow() {
        for code in ["DEU", "DE", "FRA", "ESP", "ITA", "IRL", "MLT", "NOR", "CHE", "SWE", "AUS", "AU",
                     "DZA", "BHR", "EGY", "IRQ", "JOR", "KWT", "LBN", "LBY", "MRT", "MAR", "OMN", "QAT", "SAU", "TUN", "ARE", "YEM",
                     "DZ", "BH", "EG", "IQ", "JO", "KW", "LB", "LY", "MR", "MA", "OM", "QA", "SA", "TN", "AE", "YE"] { XCTAssertTrue(StoreCountry.hidesFertileWindow(code), code) }
        for code in ["USA", "US", "GBR", "GB", "CAN", "MEX", "BRA", "JPN", "KOR", "TWN", ""] { XCTAssertFalse(StoreCountry.hidesFertileWindow(code), code) }
    }

    // MARK: Reports

    private func reports(_ lengths: [Int], days: [Int]? = nil, usual: Int? = nil) -> [CycleReport] {
        var journal = Journal(), start = Day(2026, 1, 3)
        journal.usualLength = usual
        let far = Day(2030, 1, 1)
        for (index, length) in (lengths + [0]).enumerated() {
            try! journal.save(Period(start: start, end: start + (days?[index] ?? 5) - 1), today: far)
            start = start + length
        }
        return CycleReport.all(Estimate(journal, today: start))
    }

    func testAReportComparesWithTheCyclesBeforeIt() {
        let report = reports([28, 28, 27, 29, 31], days: [5, 5, 5, 5, 6, 5])[0]
        XCTAssertEqual(report.length, 31)
        XCTAssertEqual(report.usualLength, 28)
        XCTAssertEqual(report.lengthLine, "3 days longer than your usual 28.")
        XCTAssertEqual(report.lines, ["Your period lasted 6 days, 1 more than usual.", "Your next period came 3 days after the expected day.", "The longest of your last 5 cycles."])
    }

    func testTheFirstReportHasNothingToCompare() {
        let all = reports([30], usual: 28)
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].lengthLine, "Your first full cycle here. The next report compares with it.")
        XCTAssertEqual(all[0].lines, ["Your period lasted 5 days.", "Your next period came 2 days after the expected day."])
    }

    func testEverySentenceOfAReport() {
        XCTAssertEqual(reports([28, 28, 29])[0].lengthLine, "1 day longer than your usual 28.")
        XCTAssertEqual(reports([28, 28, 27])[0].lengthLine, "1 day shorter than your usual 28.")
        XCTAssertEqual(reports([28, 28, 25])[0].lengthLine, "3 days shorter than your usual 28.")
        XCTAssertEqual(reports([28, 28, 29])[0].timingLine, "Your next period came 1 day after the expected day.")
        XCTAssertEqual(reports([28, 28, 27])[0].timingLine, "Your next period came 1 day before the expected day.")
        XCTAssertEqual(reports([28, 28, 24])[0].timingLine, "Your next period came 4 days before the expected day.")
        XCTAssertEqual(reports([28, 28], days: [5, 5, 5])[0].periodLine, "Your period lasted 5 days, your usual.")
        XCTAssertEqual(reports([28, 28], days: [5, 6, 5])[0].periodLine, "Your period lasted 6 days, 1 more than usual.")
        XCTAssertEqual(reports([28, 28], days: [5, 3, 5])[0].periodLine, "Your period lasted 3 days, 2 fewer than usual.")
        XCTAssertEqual(reports([28], days: [1, 5])[0].periodLine, "Your period lasted 1 day.")
        XCTAssertNil(reports([28, 28, 30])[0].placeLine, "two are too few to compare with")
        XCTAssertEqual(reports([27, 28, 29, 30])[0].placeLine, "The longest of your last 4 cycles.")
        XCTAssertEqual(reports([27, 28, 29, 29])[0].placeLine, "Within your recent range of 27 to 29 days.")
        XCTAssertEqual(reports([27, 28, 29, 27])[0].placeLine, "Within your recent range of 27 to 29 days.")
        XCTAssertEqual(reports([27, 28, 29, 26])[0].placeLine, "The shortest of your last 4 cycles.")
        XCTAssertNil(reports([28, 28, 28, 28])[0].placeLine)
    }

    /// From one start to the day before the next, compared with six cycles at most. Bleeding again within two weeks is no cycle.
    func testWhatAReportCovers() {
        let all = reports([40, 28, 28, 28, 28, 28, 28, 30])
        XCTAssertEqual(all[0].start, Day(2026, 1, 3) + 208)
        XCTAssertEqual(all[0].end, Day(2026, 1, 3) + 237)
        XCTAssertEqual(all[0].earlier, [28, 28, 28, 28, 28, 28])
        XCTAssertEqual(all.last?.end, Day(2026, 1, 3) + 39)
        XCTAssertEqual(reports([28, 15, 28]).map(\.length), [28, 15, 28])
        XCTAssertEqual(reports([28, 14, 28]).map(\.length), [28, 28])
    }

    func testReportsNewestFirstWithoutGaps() {
        XCTAssertEqual(reports([28, 27, 29, 58, 28]).map(\.length), [28, 29, 27, 28])
        XCTAssertTrue(reports([]).isEmpty)
        XCTAssertEqual(reports([28, 28]).first?.lengthLine, "The same as your usual.")
        XCTAssertEqual(reports([28, 28]).first?.timingLine, "Your next period came on the expected day.")
    }

    func testReportsNeverGiveMedicalMeaning() {
        for lengths in [[21, 20, 22, 19], [40, 44, 38, 60], [28, 28, 28, 28], [16, 70, 25]] {
            for report in reports(lengths) {
                let words = ([report.lengthLine] + report.lines).joined(separator: " ").lowercased()
                for claim in ["normal", "healthy", "irregular", "abnormal", "doctor", "pregnan", "ovulat", "fertil", "should", "risk"] { XCTAssertFalse(words.contains(claim), words) }
            }
        }
    }

    // MARK: Arabic

    func testArabicCountsInSixWays() {
        let forms = [0: "zero", 1: "one", 2: "two", 3: "few", 10: "few", 11: "many", 28: "many", 99: "many", 100: "other", 102: "other", 103: "few", 111: "many"]
        for (count, form) in forms { XCTAssertEqual(arabicCount(count), form, "\(count)") }
        XCTAssertEqual(digits(1024), "1024", "English keeps plain numbers")
    }

    // MARK: Colors

    func testTheFirstVersionHasTwoColorsAndTheNewestIsLast() {
        XCTAssertGreaterThanOrEqual(PetalColor.allCases.count, 2, "the free one, and at least one for the plan")
        XCTAssertNotEqual(PetalColor.newest, .cyclamen)
        for color in PetalColor.allCases { XCTAssertEqual(color.hexes.count, 8, color.rawValue) }
        XCTAssertEqual(Set(PetalColor.allCases.map(\.hexes)).count, PetalColor.allCases.count, "no color twice")
    }

    func testTheColorGoesBackWhenThePlanEnds() {
        XCTAssertEqual(PetalColor.shown(chosen: .iris, paid: true), .iris)
        XCTAssertEqual(PetalColor.shown(chosen: .iris, paid: false), .cyclamen)
        XCTAssertEqual(PetalColor.shown(chosen: nil, paid: true), .cyclamen)
    }
}
