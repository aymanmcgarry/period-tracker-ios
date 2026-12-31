import SwiftUI
import UIKit
@testable import Cyclamen

/// One way through the app. `whole` and `long` pages are drawn taller than any iPhone, so nothing is out of sight.
@MainActor
struct Walk {
    let name: String
    var arguments = "-demo five"
    var height: CGFloat = 874
    var letters = UIContentSizeCategory.large
    var dark = false
    /// Not plain closures, or Swift takes the steps after the brackets for one of these.
    struct Change { let make: (AppModel) -> Void }
    struct Page { let make: (AppModel) -> AnyView }
    var prepare = Change { _ in }
    var page = Page { _ in AnyView(RootView()) }
    var steps: (Walker) async throws -> Void = { try await $0.look("Opened") }

    func go(_ goesOn: @escaping (Walker.Step) -> Bool = { _ in true }) async -> (steps: [Walker.Step], problem: Error?) {
        do {
            let walker = try Walker(arguments, height: height, letters: letters, dark: dark, prepare: prepare.make, page: page.make)
            walker.goesOn = goesOn
            defer { walker.leave() }
            do { try await steps(walker) } catch is Walker.Stopped {} catch { return (walker.steps, error) }
            return (walker.steps, nil)
        } catch { return ([], error) }
    }
}

@MainActor
enum Walks {
    /// Above about 2,700 a simulator draws nothing but black.
    static let whole: CGFloat = 1700, long: CGFloat = 2700
    static let all = [setup, today, sheets, calendar, dates, plan, reports, settings, locks, widgets, large].flatMap { $0 }

    private static func page(_ view: some View) -> Walk.Page { Walk.Page { _ in AnyView(view) } }
    private static let noted = "-demo five -notes", paid = "-demo five -paid", ended = "-demo five -plan-ended -petals iris -notes"

    // MARK: Setup

    static let setup: [Walk] = [
        Walk(name: "setup", arguments: "-fresh") {
            try await $0.look("Opened")
            try await $0.tap("Add my last period")
            try await $0.tap("Month before")
            try await $0.tap("Month after")
            try await $0.tap("Saturday, December 12")
            try await $0.tap("Wednesday, December 16")
            try await $0.tap("Save")
            try await $0.more("Usual cycle length")
            try await $0.less("Usual cycle length")
            try await $0.less("Usual cycle length")
            try await $0.tap("Continue")
            try await $0.tap("Back")
            try await $0.tap("Back", "Back to the dates")
            try await $0.tap("Back", "Back to the start")
            try await $0.tap("Add my last period", "The dates are kept")
            try await $0.tap("Save", "Saved again")
            try await $0.tap("Continue", "Continued again")
            try await $0.tap("No, just my period, You can change this later")
            try await $0.tap("Yes, show it, Six estimated days between two periods")
            try await $0.tap("No, just my period, You can change this later", "No again")
            try await $0.tap("Show my cycle")
        },
        Walk(name: "setup-not-over", arguments: "-fresh") {
            try await $0.tap("Add my last period")
            try await $0.tap("Tuesday, December 1")
            try await $0.tap("It hasn’t ended yet", "Too long ago")
            try await $0.tap("Tuesday, December 22")
            try await $0.tap("Sunday, December 20", "Starts over")
            try await $0.tap("It hasn’t ended yet")
            try await $0.tap("I’m not sure")
            try await $0.tap("Show my cycle")
        },
        Walk(name: "setup-too-long", arguments: "-fresh") {
            try await $0.tap("Add my last period")
            try await $0.tap("Month before")
            try await $0.tap("Month before", "October")
            try await $0.tap("Saturday, October 31")
            try await $0.tap("Month after")
            try await $0.tap("Monday, November 30")
            try await $0.tap("Save", "Too long")
            try await $0.tap("Sunday, November 1", "No problem any more")
            try await $0.tap("Monday, November 30", "Thirty days are fine")
            try await $0.tap("Save")
        },
        Walk(name: "setup-germany", arguments: "-fresh -store DEU", prepare: Walk.Change { $0.noteStore("DEU") }) {
            try await $0.tap("Add my last period")
            try await $0.tap("Saturday, December 12")
            try await $0.tap("Wednesday, December 16")
            try await $0.tap("Save")
            try await $0.tap("Continue", "Straight to Today")
        },
        Walk(name: "setup-shortest", arguments: "-fresh", prepare: Walk.Change { $0.change { $0.setup = SetupAnswers(step: .length, start: Day(2026, 12, 12), end: Day(2026, 12, 16), length: 21) } }) {
            try await $0.less("Usual cycle length")
            try await $0.less("Usual cycle length")
        },
        Walk(name: "setup-longest", arguments: "-fresh", prepare: Walk.Change { $0.change { $0.setup = SetupAnswers(step: .length, start: Day(2026, 12, 12), end: Day(2026, 12, 16), length: 59) } }) {
            try await $0.more("Usual cycle length")
            try await $0.more("Usual cycle length")
        },
        Walk(name: "setup-small", arguments: "-fresh", height: 667) {
            try await $0.tap("Add my last period")
            try await $0.tap("Saturday, December 12")
        },
    ]

    // MARK: Today

    static let today: [Walk] = [
        Walk(name: "today-start", arguments: "-demo five -today 2027-01-09") {
            try await $0.look("Opened")
            try await $0.tap("My period started")
            try await $0.tap("Friday, Jan 8")
            try await $0.tap("Other, Pick")
            try await $0.pick(0, Day(2027, 1, 5).date(), "January 5")
            try await $0.tap("Today, Jan 9")
            try await $0.tap("Friday, Jan 8", "Yesterday again")
            try await $0.tap("Save start date")
            try await $0.tap("Undo")
        },
        Walk(name: "today-start-other", arguments: "-demo five -today 2027-01-09") {
            try await $0.tap("My period started")
            try await $0.tap("Other, Pick")
            try await $0.pick(0, Day(2026, 12, 14).date(), "December 14")
            try await $0.tap("Save start date", "Overlaps")
            try await $0.pick(0, Day(2027, 1, 6).date(), "January 6")
            try await $0.tap("Cancel")
        },
        Walk(name: "today-end", arguments: "-demo open -today 2027-01-12") {
            try await $0.look("Opened")
            try await $0.tap("My period ended")
            try await $0.tap("Change dates")
            try await $0.tap("It hasn’t ended yet")
            try await $0.tap("Add the last day")
            try await $0.tap("Save changes")
            try await $0.tap("Change dates", "From Today")
        },
        Walk(name: "today-end-done", arguments: "-demo open -today 2027-01-12", prepare: Walk.Change { $0.change { $0.settings.ratingAsked = Day(2027, 1, 1) } }) {
            try await $0.tap("My period ended")
            try await $0.tap("Done")
        },
        Walk(name: "today-forgotten", arguments: "-demo open -today 2027-01-29") {
            try await $0.look("Opened")
            try await $0.tap("Add the last day")
            try await $0.tap("Save changes")
        },
        Walk(name: "today-note") {
            try await $0.look("Opened")
            try await $0.tap("How was today?")
            try await $0.tap("Cramps")
            try await $0.tap("Low mood")
            try await $0.tap("Cramps", "Cramps off")
            try await $0.tap("Save")
            try await $0.tap("How was today?", "Opened again")
            try await $0.tap("Headache")
            try await $0.tap("Cancel")
        },
        Walk(name: "today-note-flow", arguments: "-demo five -today 2026-12-14") {
            try await $0.tap("How was today?")
            try await $0.tap("Heavy")
            try await $0.tap("Light")
            try await $0.tap("Light", "Light off")
            try await $0.tap("Medium")
            try await $0.tap("Save")
        },
        Walk(name: "today-empty", prepare: Walk.Change { model in model.change { $0.journal = Journal() } }) {
            try await $0.look("Opened")
            try await $0.tap("Add my last period")
            try await $0.tap("Cancel")
        },
        Walk(name: "today-late", arguments: "-demo five -today 2027-01-12"),
        Walk(name: "today-very-late", arguments: "-demo five -today 2027-01-20"),
        Walk(name: "today-long-ago", arguments: "-demo five -today 2027-04-20"),
        Walk(name: "today-fertile", arguments: "-demo five -today 2026-12-25 -paid -petals iris"),
        Walk(name: "today-waiting", arguments: "-demo five -today 2026-12-30"),
        Walk(name: "today-plan-ended", arguments: ended),
        Walk(name: "today-plan-by-itself", prepare: Walk.Change { model in model.change { $0.settings.firstVisit = Day(2026, 12, 20) } }) {
            try await $0.look("Opened")
            try await Task.sleep(for: .seconds(1.2))
            try await $0.look("The price page")
            try await $0.tap("Not now")
            try await Task.sleep(for: .seconds(1.2))
            try await $0.look("Not twice")
        },
        Walk(name: "today-no-plan-when-late", arguments: "-demo five -today 2027-01-12", prepare: Walk.Change { model in model.change { $0.settings.firstVisit = Day(2026, 12, 20) } }) {
            try await Task.sleep(for: .seconds(1.2))
            try await $0.look("Nothing comes")
        },
        Walk(name: "today-midnight") { walker in
            try await walker.tap("My period started")
            try await walker.tap("Save start date")
            walker.place.phase = .background
            try await walker.look("Away")
            Demo.arguments += ["-today", "2026-12-25"]
            walker.place.phase = .active
            try await walker.look("Back, and no Undo any more")
        },
        Walk(name: "today-next-day") { walker in
            try await walker.look("Opened")
            Demo.arguments = Demo.arguments.map { $0 == "2026-12-24" ? "2026-12-25" : $0 }
            walker.place.phase = .background
            try await walker.look("Away")
            walker.place.phase = .active
            try await walker.look("The next day")
        },
        Walk(name: "file-does-not-open", prepare: Walk.Change { model in
            for file in [Store.file, Store.spare] { try? Data("{".utf8).write(to: file) }
            model.load()
        }) {
            try await $0.look("Opened")
            try? FileManager.default.removeItem(at: Store.file)
            try? FileManager.default.removeItem(at: Store.spare)
            try await $0.tap("Try again")
        },
    ]

    // MARK: Pages that open over another one

    static let sheets: [Walk] = [
        Walk(name: "ended-sheet", page: page(EndedSheet(period: Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16))))) {
            try await $0.look("Opened")
            try await $0.tap("Change dates")
        },
        Walk(name: "edit-sheet", page: page(EditSheet(period: Period(start: Day(2026, 11, 14), end: Day(2026, 11, 18)), tapped: Day(2026, 11, 15)))) {
            try await $0.look("Opened")
            try await $0.pick(1, Day(2026, 11, 10).date(), "The end is too early")
            try await $0.tap("Save changes", "Says so")
            try await $0.pick(1, Day(2026, 12, 13).date(), "The end is in the next period")
            try await $0.tap("Save changes", "Overlaps")
            try await $0.pick(1, Day(2026, 11, 20).date(), "Two days longer")
            try await $0.pick(0, Day(2026, 11, 13).date(), "One day earlier")
            try await $0.tap("Save changes", "Saved")
        },
        Walk(name: "edit-sheet-note", arguments: noted, page: page(EditSheet(period: Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16)), tapped: Day(2026, 12, 13)))) {
            try await $0.look("Opened")
            try await $0.tap("Flow and symptoms, Dec 13")
            try await $0.tap("Save")
        },
        Walk(name: "edit-sheet-delete", page: page(EditSheet(period: Period(start: Day(2026, 11, 14), end: Day(2026, 11, 18))))) {
            try await $0.tap("Delete this period")
            try await $0.tap("Cancel")
            try await $0.tap("Delete this period", "Asks again")
            try await $0.tap("Delete")
        },
        Walk(name: "add-sheet", arguments: noted, page: page(AddPeriodSheet(startingAt: Day(2026, 12, 22)))) {
            try await $0.look("Opened")
            try await $0.tap("Symptoms, Dec 22")
        },
        Walk(name: "add-several", page: page(AddPeriodSheet())) {
            try await $0.look("Opened")
            try await $0.tap("Friday, June 26")
            try await $0.tap("Tuesday, June 30")
            try await $0.tap("Save")
            try await $0.tap("Wednesday, May 27")
            try await $0.tap("Sunday, May 31")
            try await $0.tap("Save", "Two saved")
        },
        Walk(name: "add-overlapping", page: page(AddPeriodSheet(month: Month(Day(2026, 11, 1))))) {
            try await $0.look("Opened")
            try await $0.tap("Thursday, November 12")
            try await $0.tap("Sunday, November 15")
            try await $0.tap("Save", "Overlaps")
            try await $0.tap("Sunday, November 1", "No problem any more")
        },
    ]

    // MARK: Calendar

    private static func calendar(_ covered: Bool = false) -> Walk.Page { page(CalendarView(isCovered: covered)) }

    static let calendar: [Walk] = [
        Walk(name: "calendar-free", arguments: noted, height: long, page: calendar()),
        Walk(name: "calendar-paid", arguments: "-demo five -paid -notes", height: long, page: calendar()) {
            try await $0.look("Opened")
            try await $0.end()
        },
        Walk(name: "calendar-before", arguments: "-demo five -paid -notes", height: long, page: calendar(true)),
        Walk(name: "calendar-ended", arguments: ended, height: long, page: calendar()),
        Walk(name: "calendar-germany", arguments: noted, height: long, prepare: Walk.Change { $0.noteStore("DEU") }, page: calendar()),
        Walk(name: "calendar-gap", arguments: "-demo gap", height: long, page: calendar()) {
            try await $0.look("Opened")
            try await $0.tap("Add it")
            try await $0.tap("Cancel")
            try await $0.tap("Nothing was missed")
            try await $0.tap("Not now")
        },
        Walk(name: "calendar-one", arguments: "-demo one", height: long, page: calendar()) {
            try await $0.look("Opened")
            try await $0.tap("Add older periods")
            try await $0.tap("Skip for now")
            try await $0.tap("Not now")
        },
        Walk(name: "calendar-edit", height: long, page: calendar()) {
            try await $0.tap("Sunday, December 13")
            try await $0.tap("Flow and symptoms, Dec 13")
            try await $0.tap("Heavy")
            try await $0.tap("Tired")
            try await $0.tap("Save", "Marked in Calendar")
            try await $0.tap("Sunday, December 13", "Opened again")
            try await $0.tap("Flow and symptoms, Dec 13", "The choices are there")
        },
        Walk(name: "calendar-note-outside", height: long, page: calendar()) {
            try await $0.tap("Tuesday, December 22")
            try await $0.tap("Symptoms, Dec 22")
            try await $0.tap("Headache")
            try await $0.tap("Save", "Marked in Calendar")
            try await $0.tap("Tuesday, December 22", "Opened again")
            try await $0.tap("Symptoms, Dec 22", "The choice is there")
            try await $0.tap("Bloating")
            try await $0.tap("Save", "Both are kept")
        },
        Walk(name: "calendar-plan-around", height: long, page: calendar()) { try await $0.tap("Plan around it, Will a trip or a wedding land on your period?") },
        Walk(name: "calendar-look-ahead", height: long, page: calendar()) { try await $0.tap("February and later, See the next 12 months, Look ahead") },
        Walk(name: "calendar-year", arguments: paid, height: long, page: calendar()) { try await $0.tap("Next 12 months") },
        Walk(name: "calendar-older", height: long, page: calendar()) { try await $0.tap("Add older periods") },
        Walk(name: "calendar-many", arguments: "-demo many", page: calendar()) {
            // It takes a moment to find this month among 480.
            try await Task.sleep(for: .seconds(2.5))
            try await $0.look("Opened")
        },
        Walk(name: "calendar-empty", height: 1200, prepare: Walk.Change { model in model.change { $0.journal = Journal() } }, page: calendar()),
        Walk(name: "calendar-health-on", arguments: "-demo five -health", height: long, page: calendar()),
        Walk(name: "older", page: page(OlderView())) {
            try await $0.look("Opened")
            try await $0.tap("Tap them in, Pick the first and last day")
        },
    ]

    // MARK: Plan around it

    static let dates: [Walk] = [
        Walk(name: "dates", height: 1100, page: page(DatesView(today: Day(2026, 12, 24)))) {
            try await $0.look("Opened")
            try await $0.tap("Month after")
            try await $0.tap("Friday, January 8")
            try await $0.tap("Sunday, January 10")
            try await $0.tap("Jan 3 to 5")
            try await $0.tap("Month after", "The price page")
        },
        Walk(name: "dates-paid", arguments: paid, height: 1100, page: page(DatesView(today: Day(2026, 12, 24)))) {
            try await $0.tap("Month after")
            for month in 2...12 { try await $0.tap("Month after", "\(month) months ahead") }
            try await $0.tap("Friday, December 10")
        },
        Walk(name: "dates-close", height: 1100, page: page(DatesView(today: Day(2026, 12, 24)))) {
            try await $0.tap("Month after")
            try await $0.tap("Month before")
            try await $0.tap("Month after", "January")
            try await $0.tap("Tuesday, January 5")
            try await $0.tap("Wednesday, January 6")
        },
        Walk(name: "dates-clear", height: 1100, page: page(DatesView(today: Day(2026, 12, 24)))) { try await $0.tap("Monday, December 28") },
        Walk(name: "dates-empty", height: 1100, prepare: Walk.Change { model in model.change { $0.journal = Journal() } }, page: page(DatesView(today: Day(2026, 12, 24)))) { try await $0.tap("Monday, December 28") },
    ]

    // MARK: The plan

    static let plan: [Walk] = [
        Walk(name: "pay", page: page(PayView {})) {
            try await $0.look("Opened")
            try await $0.tap("Privacy")
        },
        Walk(name: "pay-colors", page: page(PayView(isAboutColors: true) {})),
        Walk(name: "pay-late", arguments: "-demo five -today 2027-01-12", page: page(PayView {})),
        Walk(name: "year", arguments: paid, height: 1300, page: page(YearView())),
        Walk(name: "year-usual", arguments: "-demo one -paid", height: 1300, page: page(YearView())),
        Walk(name: "year-empty", arguments: paid, height: 1300, prepare: Walk.Change { model in model.change { $0.journal = Journal() } }, page: page(YearView())),
        Walk(name: "patterns-free", height: 1000, page: page(PatternsView())) {
            try await $0.look("Opened")
            try await $0.tap("Page for my doctor")
        },
        Walk(name: "patterns-free-pay", page: page(PatternsView())) { try await $0.tap("See my patterns") },
        Walk(name: "patterns-ended", arguments: ended, height: 1000, page: page(PatternsView())),
        Walk(name: "patterns-paid", arguments: "-demo five -paid -notes", height: 1300, page: page(PatternsView())) {
            try await $0.look("Opened")
            try await $0.tap("All 5 cycle reports")
        },
        Walk(name: "patterns-paid-doctor", arguments: paid, height: 1300, page: page(PatternsView())) { try await $0.tap("Page for my doctor") },
        Walk(name: "patterns-one", arguments: "-demo one -paid", page: page(PatternsView())) {
            try await $0.look("Opened")
            try await $0.tap("Page for my doctor")
        },
        Walk(name: "patterns-two", arguments: "-demo one -paid", height: 1100, prepare: Walk.Change { _ = $0.merge([Period(start: Day(2026, 11, 14), end: Day(2026, 11, 14))]) }, page: page(PatternsView())),
        Walk(name: "tabs", arguments: "-demo five -paid -offer") {
            try await $0.look("Opened")
            try await $0.tap("Calendar", "Offers a reminder")
            try await $0.tap("Not now")
            try await $0.tap("Patterns")
            try await $0.tap("Today", "No new report any more")
        },
        Walk(name: "tabs-free") {
            try await $0.tap("Calendar")
            try await $0.tap("Patterns")
        },
    ]

    // MARK: Reports, colors, the doctor's page

    static let reports: [Walk] = [
        Walk(name: "reports", arguments: "-demo five -paid -notes", height: whole, page: page(ReportsView())),
        Walk(name: "colors-free", height: 1000, page: page(ColorsView())) {
            try await $0.look("Opened")
            try await $0.tap("Iris", "The price page")
        },
        Walk(name: "colors-paid", arguments: paid, height: 1000, page: page(ColorsView())) {
            try await $0.look("Opened")
            try await $0.tap("Iris")
            try await $0.tap("Cyclamen")
        },
        Walk(name: "colors-ended", arguments: ended, height: 1000, page: page(ColorsView())) { try await $0.tap("Cyclamen") },
        Walk(name: "doctor", arguments: noted, height: 1000, page: page(DoctorView())) {
            try await $0.look("Opened")
            try await $0.tap("Add flow and symptoms")
        },
        Walk(name: "doctor-full", arguments: noted, page: Walk.Page { model in
            for back in 0..<5 { for (index, flow) in DayNote.Flow.allCases.enumerated() { model.change { $0.journal.save(DayNote(day: Day(2026, 12, 12) - back * 28 + index, flow: flow, symptoms: Set(DayNote.Symptom.allCases))) } } }
            return AnyView(DoctorPage(estimate: model.estimate).scaleEffect(402 / 612))
        }),
        Walk(name: "doctor-gap", arguments: "-demo gap", page: Walk.Page { AnyView(DoctorPage(estimate: $0.estimate).scaleEffect(402 / 612)) }),
        Walk(name: "doctor-open", arguments: "-demo open -today 2027-01-12", page: Walk.Page { AnyView(DoctorPage(estimate: $0.estimate).scaleEffect(402 / 612)) }),
    ]

    // MARK: Settings

    static let settings: [Walk] = [
        Walk(name: "settings", height: whole, page: page(SettingsView())) {
            try await $0.look("Opened")
            try await $0.tap("Show fertile window")
            try await $0.tap("Show fertile window", "Shown again")
            try await $0.tap("Delete everything, Erases every date and note in this app")
            try await $0.tap("Cancel")
            try await $0.tap("Delete everything, Erases every date and note in this app", "Asks again")
            try await $0.tap("Delete everything", "Gone")
        },
        Walk(name: "settings-paid", arguments: "-demo five -paid -reminder", height: whole, page: page(SettingsView())) {
            try await $0.look("Opened")
            try await $0.pick(0, Day(2026, 12, 24).date(hour: 20, minute: 45), "Quarter to nine")
            try await $0.tap("Reminder, Before your next period", "Off")
        },
        Walk(name: "settings-cancelled", arguments: "-demo five -cancelled -health", height: whole, page: page(SettingsView())),
        Walk(name: "settings-ended", arguments: ended, height: whole, page: page(SettingsView())),
        Walk(name: "settings-one", arguments: "-demo one", height: whole, page: page(SettingsView())) {
            try await $0.look("Opened")
            try await $0.turn(1, "One more")
            try await $0.turn(-1, "One less")
        },
        Walk(name: "settings-germany", height: whole, prepare: Walk.Change { $0.noteStore("DEU") }, page: page(SettingsView())),
        Walk(name: "settings-empty", height: whole, prepare: Walk.Change { model in model.change { $0.journal = Journal() } }, page: page(SettingsView())),
        Walk(name: "settings-lock", arguments: "-demo five -unlock", height: whole, page: page(SettingsView())) {
            try await $0.tap("Lock with Face ID")
            try await $0.tap("Lock with Face ID", "Off again")
        },
        Walk(name: "settings-no-lock", arguments: "-demo five -stay-locked", height: whole, page: page(SettingsView())) { try await $0.tap("Lock with Face ID", "Refused") },
        Walk(name: "settings-how", height: whole, page: page(SettingsView())) { try await $0.tap("How estimates work") },
        Walk(name: "settings-privacy", height: whole, page: page(SettingsView())) { try await $0.tap("Privacy") },
        Walk(name: "settings-older", height: whole, page: page(SettingsView())) { try await $0.tap("Add older periods, From Health, by hand or a saved copy") },
        Walk(name: "settings-doctor", height: whole, page: page(SettingsView())) { try await $0.tap("Page for my doctor, Your dates on one page, to share or print") },
        Walk(name: "settings-colors", height: whole, page: page(SettingsView())) { try await $0.tap("New each month, Flower colors and cycle reports") },
        Walk(name: "settings-pay", height: whole, page: page(SettingsView())) { try await $0.tap("Cyclamen Plus, 12 months, widgets, patterns, reports") },
        Walk(name: "how-germany", height: 1000, prepare: Walk.Change { $0.noteStore("DEU") }, page: page(HowView())),
        Walk(name: "reminder-offer", page: page(ReminderOffer())) {
            try await $0.look("Opened")
            try await $0.tap("Not now")
        },
    ]

    // MARK: The lock

    static let locks: [Walk] = [
        Walk(name: "lock-page", page: page(LockView())),
        Walk(name: "lock", arguments: "-demo five -lock -unlock") { walker in
            try await walker.look("Opened")
            walker.place.phase = .inactive
            try await walker.look("In between")
            walker.place.phase = .active
            try await walker.look("Unlocked")
            walker.place.phase = .inactive
            try await walker.look("Covered")
            walker.place.phase = .background
            try await walker.look("Locked again")
            walker.place.phase = .active
            try await walker.look("Unlocked again")
        },
        Walk(name: "lock-stays", arguments: "-demo five -lock -stay-locked") { walker in
            walker.place.phase = .inactive
            try await walker.look("In between")
            walker.place.phase = .active
            try await walker.look("Still locked")
        },
    ]

    // MARK: Widgets

    static let widgets: [Walk] = [
        Walk(name: "widgets-free", page: page(WidgetGallery())),
        Walk(name: "widgets-paid", arguments: "-demo five -paid -petals iris", page: page(WidgetGallery())),
        Walk(name: "widgets-tinted", arguments: "-demo five -paid -tinted", page: page(WidgetGallery())),
        Walk(name: "widgets-ended", arguments: ended, page: page(WidgetGallery())),
        Walk(name: "widgets-long-ago", arguments: "-demo five -paid -today 2027-04-20", page: page(WidgetGallery())),
        Walk(name: "widgets-late", arguments: "-demo five -paid -today 2027-01-20", page: page(WidgetGallery())),
    ]

    // MARK: The largest letters, and dark

    private static let largest = UIContentSizeCategory.accessibilityExtraExtraExtraLarge
    static let large: [Walk] = [
        Walk(name: "large-setup", arguments: "-fresh", letters: largest) { try await $0.tap("Add my last period") },
        Walk(name: "large-today", height: 1800, letters: largest) {
            try await $0.look("Opened")
            try await $0.tap("My period started")
            try await $0.tap("Other, Pick")
            try await $0.tap("Save start date")
        },
        Walk(name: "large-ended", arguments: "-demo open -today 2027-01-12", height: 1500, letters: largest) {
            try await $0.tap("My period ended")
            try await $0.tap("Change dates")
        },
        Walk(name: "large-note", height: 1700, letters: largest, page: page(NoteSheet(day: Day(2026, 12, 14)))),
        Walk(name: "large-calendar", arguments: "-demo gap", height: long, letters: largest, page: calendar()) {
            try await $0.look("Opened")
            try await $0.end()
        },
        Walk(name: "large-dates", height: 2400, letters: largest, page: page(DatesView(today: Day(2026, 12, 24)))) { try await $0.tap("Monday, December 28") },
        Walk(name: "large-pay", height: 2300, letters: largest, page: page(PayView {})),
        Walk(name: "large-year", arguments: paid, height: 1900, letters: largest, page: page(YearView())),
        Walk(name: "large-patterns", arguments: "-demo five -paid -notes", height: long, letters: largest, page: page(PatternsView())) {
            try await $0.look("Opened")
            try await $0.end()
        },
        Walk(name: "large-colors", height: 1500, letters: largest, page: page(ColorsView())),
        Walk(name: "large-doctor", arguments: noted, height: 1700, letters: largest, page: page(DoctorView())),
        Walk(name: "large-settings", arguments: "-demo five -reminder", height: long, letters: largest, page: page(SettingsView())) {
            try await $0.look("Opened")
            try await $0.end()
        },
        Walk(name: "large-how", height: long, letters: largest, page: page(HowView())) {
            try await $0.look("Opened")
            try await $0.end()
        },
        Walk(name: "large-privacy", height: long, letters: largest, page: page(PrivacyView())) {
            try await $0.look("Opened")
            try await $0.end()
        },
        Walk(name: "large-offer", height: 1900, letters: largest, page: page(ReminderOffer())),
        Walk(name: "dark-calendar", arguments: noted, height: long, dark: true, page: calendar()),
        Walk(name: "dark-patterns", arguments: "-demo five -paid", height: 1300, dark: true, page: page(PatternsView())),
        Walk(name: "dark-settings", height: whole, dark: true, page: page(SettingsView())),
        Walk(name: "dark-edit", dark: true, page: page(EditSheet(period: Period(start: Day(2026, 12, 12), end: Day(2026, 12, 16)), tapped: Day(2026, 12, 13)))),
        Walk(name: "dark-setup", arguments: "-fresh", dark: true) {
            try await $0.tap("Add my last period")
            try await $0.tap("Saturday, December 12")
        },
    ]
}
