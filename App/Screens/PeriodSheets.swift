import SwiftUI

/// Step 13: today is already picked, yesterday is one tap away.
struct StartSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    @State private var picked: Day?
    @State private var other = false
    @State private var problem: String?
    var saved: (Period) -> Void = { _ in }

    var body: some View {
        let today = model.today, day = picked ?? today
        SheetPage(title: "When did it start?") {
            // Side by side there is no room for very large letters.
            let row = size.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            row {
                chip(Words.atStart(Words.weekday(today - 1)), Words.short(today - 1), on: !other && day == today - 1) { other = false; picked = today - 1 }
                chip("Today", Words.short(today), on: !other && day == today) { other = false; picked = today }
                chip("Other", "Pick", on: other) { other = true; if day >= today - 1 { picked = today - 2 } }
            }
            if other { DateField(label: "Started", day: Binding { day } set: { picked = $0 }, range: (today - 90)...today) }
            Problem(text: problem)
        } bottom: {
            Button("Save start date") {
                problem = model.save(Period(start: day))
                if problem == nil { saved(Period(start: day)); dismiss() }
            }
            .buttonStyle(BigButton())
            Button("Cancel") { dismiss() }.buttonStyle(QuietButton())
        }
        .onChange(of: day) { problem = nil }
    }

    private func chip(_ top: String, _ bottom: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(say(top)).font(.text(15, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(say(bottom)).font(.title(21, .headline)).tight(-0.4).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: 74).padding(.horizontal, 6)
            .background(on ? Theme.red : Theme.pink, in: .rect(cornerRadius: 20)).foregroundStyle(on ? .white : Theme.ink)
        }
        .buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Step 15: what was saved, and the next estimate.
struct EndedSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    let period: Period
    @State private var changes = false

    var body: some View {
        if changes {
            EditSheet(period: period)
        } else {
            SheetPage(title: say("Saved. {0}.", Words.days(period.length ?? 1))) {
                VStack(spacing: 0) {
                    line("Started", Words.medium(period.start))
                    line("Ended", period.end.map(Words.medium) ?? "")
                    line("Next period", model.estimate.nextPeriod.map { say("about {0}", Words.short($0)) } ?? "", last: true)
                }
            } bottom: {
                Button("Done") { dismiss() }.buttonStyle(BigButton())
                Button("Change dates") { changes = true }.buttonStyle(QuietButton())
            }
        }
    }

    private func line(_ label: String, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            SideBySide { Text(say(label)).font(.text(17, .semibold)); if !size.isAccessibilitySize { Spacer() }; Text(value).font(.text(17, .bold)) }
                .frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(Theme.ink).padding(.vertical, 14)
            if !last { Rectangle().fill(Theme.line).frame(height: 1.5) }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Step 10: change or delete any period.
struct EditSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let period: Period
    /// The day that was tapped in Calendar.
    var tapped: Day?
    @State private var showsNote = false
    @State private var start: Day
    @State private var end: Day?
    @State private var problem: String?
    @State private var asksDelete = false

    init(period: Period, tapped: Day? = nil) {
        self.period = period
        self.tapped = tapped
        _start = State(initialValue: period.start)
        _end = State(initialValue: period.end)
    }

    var body: some View {
        if showsNote, let tapped { NoteSheet(day: tapped, note: model.journal.note(on: tapped)) } else { dates }
    }

    private var dates: some View {
        let today = model.today
        return SheetPage(title: end.map { $0 >= start ? Words.range(start...$0) : "Fix the dates" } ?? say("Started {0}", Words.short(start)),
                  detail: end.map { $0 >= start ? Words.days($0 - start + 1) : "The last day is before the first day." } ?? "Not over yet") {
            DateField(label: "Started", day: $start, range: Day(2000, 1, 1)...today)
            if let last = end {
                DateField(label: "Ended", day: Binding { last } set: { end = $0 }, range: Day(2000, 1, 1)...today)
            } else {
                Button("Add the last day") { end = min(today, start + model.estimate.periodDays - 1) }.buttonStyle(QuietButton())
            }
            if period == model.journal.last, end != nil, today - start < Estimate.openPeriodDays {
                Button("It hasn’t ended yet") { end = nil }.buttonStyle(QuietButton())
            }
            if let tapped { Button(say("Flow and symptoms, {0}", Words.short(tapped))) { showsNote = true }.buttonStyle(QuietButton()) }
            Problem(text: problem)
        } bottom: {
            Button("Save changes") {
                problem = model.save(Period(start: start, end: end), replacing: period)
                if problem == nil { dismiss() }
            }
            .buttonStyle(BigButton())
            Button("Delete this period") { asksDelete = true }.buttonStyle(QuietButton(ink: Theme.danger))
        }
        .onAppear {
            // Opened to add a forgotten last day, so suggest one.
            if period.end == nil, today - period.start >= Estimate.openPeriodDays { end = period.start + model.estimate.periodDays - 1 }
        }
        .onChange(of: start) { problem = nil }.onChange(of: end) { problem = nil }
        // An alert, because since iOS 26 the other kind of question shows no Cancel.
        .alert("Delete this period?", isPresented: $asksDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { model.delete(period); dismiss() }
        }
    }
}

/// Add periods by tapping their first and last day, one after another.
struct AddPeriodSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var picked: PickedDays
    @State private var month: Month?
    @State private var added = 0
    @State private var problem: String?
    @State private var showsNote = false
    private let tapped: Day?

    init(startingAt day: Day? = nil, month: Month? = nil) {
        tapped = day
        _picked = State(initialValue: PickedDays(start: day))
        _month = State(initialValue: month ?? day.map { Month($0) })
    }

    var body: some View {
        if showsNote, let tapped { NoteSheet(day: tapped, note: model.journal.note(on: tapped)) } else { picker }
    }

    private var picker: some View {
        let first = model.journal.periods.first
        return Page(title: added == 0 ? "Add a period" : AppModel.added(added), close: { dismiss() }) {
            PeriodPicker(picked: $picked, latest: model.today, logged: model.journal.periods, month: month ?? first.map { Month($0.start).advanced(by: -1) })
                .id(added).padding(.top, 20)
            Problem(text: problem).padding(.top, 12)
        } bottom: {
            Button("Save") {
                guard let start = picked.start, let end = picked.end else { return }
                problem = model.save(Period(start: start, end: end))
                if problem == nil { month = Month(start).advanced(by: -1); picked = PickedDays(); added += 1 }
            }
            .buttonStyle(BigButton()).disabled(picked.end == nil)
            if let tapped, added == 0 { Button(say("Symptoms, {0}", Words.short(tapped))) { showsNote = true }.buttonStyle(QuietButton()) }
            Button(added == 0 ? "Cancel" : "Done") { dismiss() }.buttonStyle(QuietButton())
        }
        .onChange(of: picked) { problem = nil }
    }
}

struct SheetPage<Content: View, Bottom: View>: View {
    let title: String
    var detail: String?
    @ViewBuilder let content: Content
    @ViewBuilder let bottom: Bottom

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(say(title)).font(.title(30)).tight(-0.9).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                    if let detail { Text(say(detail)).font(.text(18)).foregroundStyle(Theme.soft) }
                }
                .fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28).padding(.top, 34)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 6) { bottom }.padding(.horizontal, 28).padding(.vertical, 8).background(Theme.paper)
        }
        .background(Theme.paper.ignoresSafeArea())
    }
}
