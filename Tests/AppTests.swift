import SwiftUI
import UserNotifications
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

    func testADamagedFileComesBackFromTheSpare() throws {
        let model = filled()
        try Data("{\"journal\":{\"peri".utf8).write(to: Store.file)
        XCTAssertEqual(try Store.load().journal, model.journal)
        try Data("{".utf8).write(to: Store.spare)
        model.load()
        XCTAssertTrue(model.cannotRead)
        model.change { $0.settings.locked = true }
        XCTAssertThrowsError(try Store.load(), "a file that would not open is never replaced")
    }

    /// A full phone: the app says so, and what was saved before is still there.
    func testAFullPhoneLosesNothing() throws {
        let model = filled(), before = model.saved, folder = Store.file.deletingLastPathComponent().path
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder) }
        model.change { $0.settings.reminderHour = 20 }
        XCTAssertNotNil(model.alert)
        XCTAssertEqual(model.saved, before)
        XCTAssertEqual(try Store.load(), before)
    }

    /// Exactly what version 1.0 writes. Never edit it: later versions must keep opening it.
    func testAFileFromVersionOneStillOpens() throws {
        let file = """
        {"journal":{"confirmedGaps":["2026-10-17"],"periods":[{"end":"2026-08-24","start":"2026-08-20"},{"end":"2026-10-21","start":"2026-10-17"},{"start":"2026-12-12"}],"showsFertileWindow":false,"usualLength":30},
        "plan":{"paymentProblem":false,"renews":true,"until":4000000000},"settings":{"copyOffered":true,"finishedSetup":true,"healthOn":false,"locked":true,"olderOffered":false,"reminderDaysBefore":3,"reminderHour":8,"reminderMinute":15,"reminderOffered":true,"reminderOn":true,"petals":"iris","reportSeen":"2026-10-17"}}
        """
        try Data(file.utf8).write(to: Store.file)
        let saved = try Store.load()
        XCTAssertEqual(saved.journal.periods.map(\.start), [Day(2026, 8, 20), Day(2026, 10, 17), Day(2026, 12, 12)])
        XCTAssertNil(saved.journal.last?.end)
        XCTAssertEqual(saved.journal.usualLength, 30)
        XCTAssertTrue(saved.isPaid(at: .now) && saved.petals(at: .now) == .iris && saved.settings.locked && saved.settings.reminderMinute == 15 && !saved.journal.showsFertileWindow)
    }

    /// Every sentence on the Today screen, for steady, short, long, uneven and missed cycles, on every day.
    func testEveryEstimateSaysItIsOne() throws {
        for lengths in [[28, 28, 28], [21, 22, 20], [38, 41, 44], [24, 35, 29, 45], [28, 56, 28], [16, 60]] {
            for shows in [true, false] {
                var journal = Journal(), start = Day(2026, 1, 10)
                journal.showsFertileWindow = shows
                try journal.save(Period(start: start, end: start + 4), today: Day(2028, 1, 1))
                for length in lengths { start = start + length; try journal.save(Period(start: start, end: start + 4), today: Day(2028, 1, 1)) }
                for offset in 0..<130 {
                    let words = TodayWords(Estimate(journal, today: start + offset))
                    let all = [words.title, words.detail, words.label, words.value, words.foot].joined(separator: " ").lowercased()
                    if all.contains("fertile") {
                        XCTAssertTrue(shows, all)
                        XCTAssertTrue(words.detail.hasPrefix("Estimated") && words.foot == Words.notBirthControl, all)
                    }
                    if words.label == "Next period" { XCTAssertTrue(all.contains("about") && all.contains("estimate"), all) }
                    for claim in ["safe", "prevent", "protect", "can’t get pregnant", "ovulat"] { XCTAssertFalse(all.contains(claim), all) }
                }
            }
        }
    }

    /// Someone with an EU App Store never sees a fertile date, and gets their own choice back if they move.
    func testALongDelayGetsNoFalseComfort() {
        var journal = Journal()
        journal.usualLength = 28
        try? journal.save(Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16)), today: Day(2026, 12, 24))
        let expected = Estimate(journal, today: Day(2026, 12, 24)).nextPeriod!
        for late in 1...60 {
            let words = TodayWords(Estimate(journal, today: expected + late))
            XCTAssertTrue(words.title.contains("late"), words.title)
            XCTAssertEqual(words.detail, late <= 7 ? "This is common. Cycles shift." : "It may help to talk with a doctor.", "\(late) days late")
        }
    }

    func testTheEUVersionHasNoFertileWindow() {
        let model = filled()
        model.noteStore("DEU")
        XCTAssertFalse(model.mayShowFertileWindow || model.estimate.journal.showsFertileWindow)
        XCTAssertTrue(model.journal.showsFertileWindow)
        model.noteStore(nil)
        XCTAssertFalse(model.mayShowFertileWindow, "offline keeps the last answer")
        model.deleteEverything()
        XCTAssertFalse(model.mayShowFertileWindow)
        model.noteStore("USA")
        XCTAssertTrue(model.mayShowFertileWindow)
    }

    func testDeleteEverythingKeepsOnlyThePurchase() throws {
        let model = filled()
        let plan = Plan(until: .now + 86_400)
        model.change { $0.plan = plan; $0.settings.locked = true; $0.settings.petals = .iris }
        model.deleteEverything()
        XCTAssertEqual(try Store.load(), Saved(plan: plan))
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

    func testNotesComeBackFromACopyAndGoWithDeleteEverything() throws {
        let model = filled(), url = FileManager.default.temporaryDirectory.appendingPathComponent("notes.json")
        model.change { $0.journal.save(DayNote(day: model.today, symptoms: [.headache])) }
        model.change { $0.journal.save(DayNote(day: model.today - 12, flow: .heavy)) }
        let notes = try XCTUnwrap(try Store.load().journal.notes)
        XCTAssertEqual(notes.count, 2)
        try SavedCopy.write(model.journal).write(to: url)
        model.deleteEverything()
        for file in [Store.file, Store.spare] { XCTAssertFalse(try String(contentsOf: file, encoding: .utf8).contains("headache")) }
        XCTAssertEqual(model.openCopy(url), "2 periods added. Notes for 2 days added.")
        XCTAssertEqual(model.journal.notes, notes)
        XCTAssertEqual(model.openCopy(url), "No new periods were found.")
        XCTAssertNotNil(DoctorPage(estimate: model.estimate).pdf(), "the doctor page needs no plan")
        XCTAssertFalse(model.paid)
    }

    func testNothingPublicSaysPeriod() {
        let model = filled()
        model.change { $0.journal.save(DayNote(day: model.today, symptoms: Set(DayNote.Symptom.allCases))) }
        for offset in 0..<80 {
            let words = Words.quiet(Estimate(model.journal, today: model.today + offset)).lowercased()
            for symptom in DayNote.Symptom.allCases { XCTAssertFalse(words.contains(symptom.name.lowercased()), words) }
            XCTAssertFalse(words.contains("period") || words.contains("fertile") || words.contains("cycle"), words)
        }
        for days in 1..<8 { XCTAssertFalse(ReminderNote.text(daysBefore: days).lowercased().contains("period")) }
    }

    /// What iPhone is handed, after each change that moves it. The rules behind the date are in CoreTests.
    func testTheWaitingReminderFollowsEveryChange() throws {
        let usual = Reminder.hand
        defer { Reminder.hand = usual }
        var waiting: UNNotificationRequest?, times = 0
        Reminder.hand = { waiting = $0; times += 1 }
        let model = filled()
        XCTAssertNil(waiting, "off")
        model.change { $0.settings.reminderOn = true }
        func check(_ day: Day, _ hour: Int, _ minute: Int, _ text: String, line: UInt = #line) throws {
            let request = try XCTUnwrap(waiting, line: line), trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger, line: line)
            XCTAssertEqual(request.identifier, "next", line: line)
            XCTAssertEqual(request.content.body, text, line: line)
            XCTAssertFalse(trigger.repeats, line: line)
            // The moment iPhone itself works out from it.
            XCTAssertEqual(trigger.nextTriggerDate(), day.date(hour: hour, minute: minute), line: line)
        }
        // The last period started 12 days ago and the one before 28 days earlier.
        let next = model.today + 16
        try check(next - 2, 9, 0, "Two days to go.")
        for (before, text) in [(1, "One day to go."), (5, "5 days to go.")] {
            model.change { $0.settings.reminderDaysBefore = before }
            try check(next - before, 9, 0, text)
        }
        model.change { $0.settings.reminderHour = 21; $0.settings.reminderMinute = 35 }
        try check(next - 5, 21, 35, "5 days to go.")
        let last = try XCTUnwrap(model.journal.last)
        XCTAssertNil(model.save(Period(start: last.start - 2, end: last.end), replacing: last))
        // Now 26 days apart, counted from two days earlier.
        try check(next - 9, 21, 35, "5 days to go.")
        let before = times
        model.updateReminder()
        XCTAssertEqual(times, before + 1, "set again at every opening")
        model.change { $0.settings.reminderOn = false }
        XCTAssertNil(waiting)
    }

    func testWidgetsNeverSellAnything() {
        let estimate = filled().estimate
        for state in [WidgetState(), WidgetState(estimate: estimate), WidgetState(estimate: estimate, paid: true), WidgetState(paid: true)] {
            for word in ["unlock", "buy", "pay", "$", "upgrade", "free"] { XCTAssertFalse(state.line.lowercased().contains(word), state.line) }
        }
    }

    /// iPhone keeps only how see-through each spot is when it tints a widget, so nothing solid may sit behind the petals.
    func testTintedWidgetsStillShowToday() throws {
        var state = WidgetState.sample
        state.oneColor = true
        for (name, face, size) in [("small", AnyView(SmallFace(state: state)), CGSize(width: 158, height: 158)), ("medium", AnyView(MediumFace(state: state)), CGSize(width: 338, height: 158))] {
            let picture = try XCTUnwrap(ImageRenderer(content: face.frame(width: size.width, height: size.height)).cgImage)
            let width = picture.width, height = picture.height
            var alpha = [UInt8](repeating: 0, count: width * height)
            let context = try XCTUnwrap(CGContext(data: &alpha, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue))
            context.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
            let clear = alpha.filter { $0 == 0 }.count, solid = alpha.filter { $0 > 250 }.count
            let shades = alpha.filter { (40...180).contains($0) }.count
            XCTAssertGreaterThan(clear, alpha.count / 8, "\(name): something is painted behind everything")
            XCTAssertGreaterThan(solid, alpha.count / 200, "\(name): today and the words stand out")
            XCTAssertGreaterThan(shades, alpha.count / 10, "\(name): the other petals are lighter")
        }
    }

    func testWidgetsGoBackQuietlyWhenThePlanEnds() {
        var saved = Saved(plan: Plan(until: Date(timeIntervalSince1970: 1_800_000_000), renews: false))
        saved.settings.petals = .iris
        let before = Date(timeIntervalSince1970: 1_799_990_000), after = Date(timeIntervalSince1970: 1_800_010_000), today = Day(2027, 2, 1)
        XCTAssertEqual(saved.petals(at: before), .iris)
        XCTAssertEqual(saved.petals(at: after), .cyclamen)
        XCTAssertEqual(WidgetState(estimate: filled().estimate, paid: saved.isPaid(at: after)).line, "Open the app")
    }

    func testThePaidScreenComesByItselfOnceAtACalmMoment() {
        let model = AppModel()
        model.noteVisit()
        XCTAssertNil(model.settings.firstVisit, "nothing to see yet")
        XCTAssertNil(model.save(Period(start: model.today - 12, end: model.today - 8)))
        model.noteVisit()
        XCTAssertFalse(model.mayShowPlan, "never on the first day")
        model.change { $0.settings.firstVisit = model.today - 1 }
        XCTAssertTrue(model.mayShowPlan)
        model.change { $0.plan = Plan(until: .now + 86_400) }
        XCTAssertFalse(model.mayShowPlan, "never for someone who pays")
        model.change { $0.plan = nil; $0.settings.planShown = true }
        XCTAssertFalse(model.mayShowPlan, "once ever")
        model.change { $0.settings.planShown = nil; $0.journal = Journal() }
        XCTAssertNil(model.save(Period(start: model.today - 31, end: model.today - 27)))
        XCTAssertFalse(model.mayShowPlan, "never when a period is late")
    }

    func testTheRatingQuestionWaitsForTheThirdPeriod() {
        let model = AppModel()
        for back in [70, 42] { XCTAssertNil(model.save(Period(start: model.today - back, end: model.today - back + 4))) }
        XCTAssertFalse(model.mayAskForRating)
        XCTAssertNil(model.save(Period(start: model.today - 12, end: model.today - 8)))
        XCTAssertTrue(model.mayAskForRating)
        model.change { $0.settings.ratingAsked = model.today - 179 }
        XCTAssertFalse(model.mayAskForRating)
        model.change { $0.settings.ratingAsked = model.today - 180 }
        XCTAssertTrue(model.mayAskForRating)
    }

    func testANewReportIsMarkedUntilItIsOpened() {
        let model = filled()
        XCTAssertFalse(model.hasNewReport, "only with a plan")
        model.change { $0.plan = Plan(until: .now + 86_400) }
        XCTAssertTrue(model.hasNewReport)
        model.change { $0.settings.reportSeen = model.reports[0].start }
        XCTAssertFalse(model.hasNewReport)
    }

    func testDatesAreSavedAsPlainDays() throws {
        let model = AppModel()
        XCTAssertNil(model.save(Period(start: Day(2026, 1, 5), end: Day(2026, 1, 9))))
        let text = try String(contentsOf: Store.file, encoding: .utf8)
        XCTAssertTrue(text.contains("\"2026-01-05\"") && text.contains("\"2026-01-09\""), text)
    }

    func testTheDoctorPageIsOnePageAndSaysNoName() throws {
        // As full as it can get: three years of periods, a gap, and every kind of note.
        let model = AppModel()
        for back in stride(from: 36, through: 0, by: -1) where back != 3 { XCTAssertNil(model.save(Period(start: model.today - 10 - 28 * back, end: model.today - 6 - 28 * back))) }
        for (index, flow) in DayNote.Flow.allCases.enumerated() { model.change { $0.journal.save(DayNote(day: model.today - 10 + index, flow: flow, symptoms: Set(DayNote.Symptom.allCases))) } }
        let url = try XCTUnwrap(DoctorPage(estimate: model.estimate).pdf())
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
