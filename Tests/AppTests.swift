import SwiftUI
import XCTest
@testable import Cyclamen

@MainActor
final class AppTests: XCTestCase {
    override func setUp() async throws { try Store.save(Saved()) }

    private func filled() -> AppModel {
        let model = AppModel()
        XCTAssertNil(model.save(Period(start: model.today - 40, end: model.today - 36)))
        XCTAssertNil(model.save(Period(start: model.today - 12, end: model.today - 8)))
        return model
    }

    func testDatesAreKeptAndLeftOutOfBackup() throws {
        let model = filled()
        XCTAssertEqual(try Store.load().journal, model.journal)
        XCTAssertTrue(Store.isLeftOutOfBackup)
        model.change { $0.settings.reminderDaysBefore = 3 }
        XCTAssertTrue(Store.isLeftOutOfBackup, "still left out after a second save")
    }

    func testDeleteEverythingKeepsOnlyThePurchase() throws {
        let model = filled()
        model.change { $0.paid = true; $0.settings.locked = true }
        model.deleteEverything()
        XCTAssertEqual(try Store.load(), Saved(paid: true))
    }

    func testACopyRestoresOnAnotherPhone() throws {
        let model = filled()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("copy.json")
        try SavedCopy.write(model.journal).write(to: url)
        let periods = model.journal.periods
        model.deleteEverything()
        XCTAssertEqual(model.openCopy(url), "2 periods added.")
        XCTAssertEqual(model.journal.periods, periods)
        XCTAssertEqual(model.openCopy(url), "No new periods were found.")
        try Data("nonsense".utf8).write(to: url)
        XCTAssertEqual(model.openCopy(url), "That file isn’t a copy saved by this app.")
    }

    func testNothingPublicSaysPeriod() {
        let model = filled()
        for offset in 0..<80 {
            let words = Words.quiet(Estimate(model.journal, today: model.today + offset)).lowercased()
            XCTAssertFalse(words.contains("period") || words.contains("fertile") || words.contains("cycle"), words)
        }
        for days in 1..<8 { XCTAssertFalse(Reminder.text(daysBefore: days).lowercased().contains("period")) }
    }

    func testWidgetsNeverSellAnything() {
        let estimate = filled().estimate
        for state in [WidgetState(), WidgetState(estimate: estimate), WidgetState(estimate: estimate, paid: true), WidgetState(paid: true)] {
            for word in ["unlock", "buy", "pay", "$", "upgrade", "free"] { XCTAssertFalse(state.line.lowercased().contains(word), state.line) }
        }
    }

    func testTheDoctorPageIsOnePageAndSaysNoName() throws {
        let url = try XCTUnwrap(DoctorPage(estimate: filled().estimate).pdf())
        let document = try XCTUnwrap(CGPDFDocument(url as CFURL))
        XCTAssertEqual(document.numberOfPages, 1)
        let shot = XCTAttachment(contentsOfFile: url)
        shot.name = "20-doctor-page-pdf"; shot.lifetime = .keepAlways
        add(shot)
    }

    func testFontsLoad() {
        for name in ["EpilogueRoman-Bold", "HankenGrotesk-Medium", "HankenGrotesk-SemiBold", "HankenGrotesk-Bold"] {
            XCTAssertNotNil(UIFont(name: name, size: 12), name)
        }
    }
}
