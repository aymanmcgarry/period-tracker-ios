import Observation
import SwiftUI
import WidgetKit

@MainActor @Observable
final class AppModel {
    private(set) var saved = Saved()
    private(set) var today = Day(.now)
    /// The file is there but would not open. Nothing gets written until it does.
    private(set) var cannotRead = false
    var alert: String?

    let health = Health()

    init() {
        #if DEBUG
        Demo.prepare()
        #endif
        load()
        refreshDay()
    }

    var journal: Journal { saved.journal }
    var settings: Settings { saved.settings }
    var paid: Bool { saved.isPaid(at: .now) }
    var mayShowFertileWindow: Bool { saved.withoutFertileWindow != true }
    var petals: PetalColor { saved.petals(at: .now) }
    var reports: [CycleReport] { CycleReport.all(estimate) }
    var hasNewReport: Bool { saved.hasNewReport(today: today, now: .now) }
    var estimate: Estimate { saved.estimate(today: today) }
    var lastMonth: Month { saved.lastMonth(today: today, now: .now) }

    func load() {
        do { saved = try Store.load(); cannotRead = false } catch { cannotRead = true }
    }

    func refreshDay() {
        #if DEBUG
        today = Demo.today ?? Day(.now)
        #else
        today = Day(.now)
        #endif
    }

    /// The one way anything gets changed: saves, then updates the widgets, the reminder and Apple Health.
    func change(_ edit: (inout Saved) -> Void) {
        guard !cannotRead else { return }
        var new = saved
        edit(&new)
        guard new != saved else { return }
        do { try Store.save(new) } catch {
            alert = say("Your change could not be saved. Your iPhone may be out of space.")
            return
        }
        let datesChanged = new.journal.periods != saved.journal.periods, healthTurnedOn = new.settings.healthOn && !saved.settings.healthOn
        saved = new
        WidgetCenter.shared.reloadAllTimelines()
        updateReminder()
        if new.settings.healthOn, datesChanged || healthTurnedOn { health.write(new.journal.periods) }
    }

    var mayShowPlan: Bool { saved.mayShowPlan(today: today, now: .now) }
    var mayAskForRating: Bool { saved.mayAskForRating(today: today) }
    func noteStore(_ country: String?) { change { $0.noteStore(country, region: Locale.current.region?.identifier) } }
    func noteVisit() { change { $0.noteVisit(today: today) } }

    // MARK: Periods

    /// Returns what is wrong, or nothing once it is saved.
    @discardableResult
    func save(_ period: Period, replacing old: Period? = nil) -> String? {
        var journal = saved.journal
        do { try journal.save(period, replacing: old, today: today) } catch {
            return (error as? Journal.Problem).map(Words.problem) ?? say("That could not be saved.")
        }
        change { $0.journal = journal }
        return nil
    }

    func delete(_ period: Period) { change { $0.journal.delete(period) } }

    /// Returns how many new periods were added.
    func merge(_ periods: [Period]) -> Int {
        var journal = saved.journal
        let count = journal.merge(periods, today: today)
        change { $0.journal = journal }
        return count
    }

    func deleteEverything() { change { $0 = $0.erased } }

    func finishSetup(_ answers: SetupAnswers) { change { $0.finishSetup(answers, today: today) } }

    // MARK: Saved copy

    func openCopy(_ url: URL) -> String {
        let allowed = url.startAccessingSecurityScopedResource()
        defer { if allowed { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let copy = try? SavedCopy.read(data) else {
            return say("That file isn’t a copy saved by this app.")
        }
        var added = (periods: 0, notes: 0)
        change { added = $0.add(copy, today: today) }
        guard added.notes > 0 else { return Self.added(added.periods) }
        let words = say(added.notes, one: "Notes for 1 day added.", many: "Notes for {0} days added.")
        return added.periods == 0 ? words : Self.added(added.periods) + " " + words
    }

    static func added(_ count: Int) -> String {
        count == 0 ? say("No new periods were found.") : say(count, one: "1 period added.", many: "{0} periods added.")
    }

    // MARK: Reminder

    func updateReminder() { Reminder.set(saved.reminder(today: today)) }

    func turnOnReminder() async -> Bool {
        guard await Reminder.ask() else { return false }
        change { $0.settings.reminderOn = true }
        return true
    }
}
