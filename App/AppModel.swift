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
    var hasNewReport: Bool { paid && reports.first.map { $0.start > settings.reportSeen ?? $0.start - 1 } ?? false }
    var estimate: Estimate { Estimate(saved.shownJournal, today: today) }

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

    // MARK: The one time the paid screen opens by itself

    /// On a later day than the first look, and never when they may be worried or have something to log.
    var mayShowPlan: Bool {
        guard !paid, settings.planShown != true, let first = settings.firstVisit, first < today else { return false }
        return switch estimate.moment { case .beforeWindow, .fertile, .waiting: true; default: false }
    }

    /// Apple's own rating question, right after someone logs the end of a period. From the third one they have finished, at most every 180 days.
    var mayAskForRating: Bool {
        journal.periods.filter { $0.end != nil }.count >= 3 && settings.ratingAsked.map { today - $0 >= 180 } ?? true
    }

    /// Offline, the last answer stays. Before the first one, the iPhone’s own region decides.
    func noteStore(_ country: String?) {
        guard let code = country ?? (saved.withoutFertileWindow == nil ? Locale.current.region?.identifier : nil) else { return }
        change { $0.withoutFertileWindow = StoreCountry.hidesFertileWindow(code) }
    }

    func noteVisit() { if settings.firstVisit == nil, !journal.periods.isEmpty { change { $0.settings.firstVisit = today } } }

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

    func deleteEverything() {
        let plan = saved.plan, without = saved.withoutFertileWindow
        change { $0 = Saved(plan: plan, withoutFertileWindow: without) }
    }

    // MARK: Saved copy

    func openCopy(_ url: URL) -> String {
        let allowed = url.startAccessingSecurityScopedResource()
        defer { if allowed { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let copy = try? SavedCopy.read(data) else {
            return say("That file isn’t a copy saved by this app.")
        }
        let count = merge(copy.periods)
        var notes = 0
        change {
            $0.journal.usualLength = $0.journal.usualLength ?? copy.usualLength
            $0.journal.confirmedGaps.formUnion(copy.confirmedGaps)
            notes = $0.journal.merge(copy.notes ?? [], today: today)
        }
        guard notes > 0 else { return Self.added(count) }
        let words = say(notes, one: "Notes for 1 day added.", many: "Notes for {0} days added.")
        return count == 0 ? words : Self.added(count) + " " + words
    }

    static func added(_ count: Int) -> String {
        count == 0 ? say("No new periods were found.") : say(count, one: "1 period added.", many: "{0} periods added.")
    }

    // MARK: Reminder

    func updateReminder() {
        let day = settings.reminderOn ? estimate.reminderDay(daysBefore: settings.reminderDaysBefore) : nil
        Reminder.set(day: day, settings: settings)
    }

    func turnOnReminder() async -> Bool {
        guard await Reminder.ask() else { return false }
        change { $0.settings.reminderOn = true }
        return true
    }
}
