import SwiftUI
import UniformTypeIdentifiers

struct CalendarView: View {
    enum Sheet: Identifiable, Hashable {
        case edit(Period, Day), add(Day), addMissing(Month)
        var id: Self { self }
    }
    enum Cover: Identifiable { case older, pay, year, dates; var id: Self { self } }

    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var size
    @State private var sheet: Sheet?
    @State private var cover: Cover?
    @State private var copy: CopyFile?
    /// Another page is in front, so there is no use in scrolling yet.
    let isCovered: Bool
    /// A new text size moves every month, and so does going from a short list to a long one.
    private struct Place: Equatable { let size: DynamicTypeSize, isLong: Bool }
    /// What this month was last put on top for.
    @State private var placed: Place?
    @State private var top: CGFloat?

    var body: some View {
        let estimate = model.estimate, now = Month(model.today)
        let first = min(now, model.journal.periods.first.map { Month($0.start) } ?? now)
        let last = model.lastMonth
        let marks = estimate.marks(in: first.first...last.last), noted = Set((model.journal.notes ?? []).map(\.day))
        let months = Month.list(from: first, through: last), wanted = Place(size: size, isLong: months.count > 12)
        ScrollViewReader { place in
            ScrollView {
                list(isLong: wanted.isLong) {
                    ForEach(months, id: \.self) { month in
                        block(month, now: now, estimate: estimate, marks: marks, noted: noted)
                        // Inside each month, so a month fills the width and scrolling to it never moves the page sideways.
                        .padding(.horizontal, 24).id(month)
                        .onGeometryChange(for: CGFloat?.self) { month == now ? $0.frame(in: .scrollView).minY : nil } action: { if month == now { top = $0 } }
                    }
                    if !model.paid { lookAhead(last).padding(.horizontal, 24) }
                }
                .padding(.top, 8).padding(.bottom, 20)
            }
            // Opens on this month however many years come before it. A jump only guesses how tall the months above are, so it repeats until the month stays put.
            .task(id: isCovered ? nil : wanted) {
                if !isCovered, placed != wanted, await open(on: now, place) { placed = wanted }
            }
        }
        .clockCover(Theme.screen)
        .safeAreaInset(edge: .bottom, spacing: 0) { legend }
        .background(Theme.screen.ignoresSafeArea())
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .edit(let period, let day): EditSheet(period: period, tapped: day).sheetLook(height: 610)
            case .add(let day): AddPeriodSheet(startingAt: day).sheetLook(large: true)
            case .addMissing(let month): AddPeriodSheet(month: month).sheetLook(large: true)
            }
        }
        .fullScreenCover(item: $cover) { cover in
            switch cover {
            case .older: OlderView()
            case .pay: PayView { self.cover = .year }
            case .year: YearView()
            case .dates: DatesView(today: model.today)
            }
        }
        .fileExporter(isPresented: Binding { copy != nil } set: { if !$0 { copy = nil } }, document: copy, contentType: .json, defaultFilename: CopyFile.name(model.today)) { result in
            if case .success = result { model.change { $0.settings.copyOffered = true } }
        }
    }

    /// False when the page went away before the month was in its place.
    private func open(on now: Month, _ place: ScrollViewProxy) async -> Bool {
        var last: CGFloat?
        for _ in 0..<40 {
            place.scrollTo(now, anchor: .top)
            guard (try? await Task.sleep(for: .milliseconds(50))) != nil else { return false }
            if let top, let last, abs(top - last) < 1, abs(top) < 200 { break }
            last = top
        }
        return true
    }

    /// One month, with what goes under this one.
    private func block(_ month: Month, now: Month, estimate: Estimate, marks: [Day: Estimate.Mark], noted: Set<Day>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(Words.atStart(month.year == now.year || month == now.advanced(by: 1) ? Words.month(month) : Words.monthAndYear(month)))
                    .font(.title(31)).tight(-0.9).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                    .lineLimit(1).minimumScaleFactor(0.5).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                // Beside the name of the month, so they scroll along and never lie on top of a day or another button.
                if month == now {
                    if model.paid { CircleButton(symbol: "square.grid.3x3.fill", label: "Next 12 months", fill: Theme.card) { cover = .year } }
                    CircleButton(symbol: "plus", label: "Add older periods", fill: Theme.card) { cover = .older }
                }
            }
            WeekdayRow()
            MonthGrid(month: month) { cell($0, marks[$0] ?? Estimate.Mark.none, isNoted: noted.contains($0)) }
            if month == now {
                if !model.journal.periods.isEmpty { planAround }
                card(estimate).padding(.top, 10)
            }
        }
    }

    /// Only a long list builds its months while scrolling. A short one is simply there, so nothing has to be guessed or measured again.
    @ViewBuilder private func list(isLong: Bool, @ViewBuilder _ content: () -> some View) -> some View {
        if isLong { LazyVStack(alignment: .leading, spacing: 26, content: content) } else { VStack(alignment: .leading, spacing: 26, content: content) }
    }

    private func cell(_ day: Day, _ mark: Estimate.Mark, isNoted: Bool) -> some View {
        let isToday = day == model.today
        return Button {
            if let period = model.journal.period(on: day, today: model.today) { sheet = .edit(period, day) } else { sheet = .add(day) }
        } label: {
            Text(digits(day.parts.day)).font(.text(17, .bold))
                .foregroundStyle(mark == .logged ? .white : mark == .expected ? Theme.onExpected : mark == .fertile ? Theme.wine : day > model.today ? Theme.soft : Theme.ink)
                .frame(width: 37, height: 37)
                .background {
                    switch mark {
                    case .logged: Drop().fill(Theme.red)
                    case .expected: Drop().fill(Theme.expected).overlay(Drop().stroke(Theme.onExpected.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3])))
                    case .fertile: Drop().fill(Theme.gold).overlay(alignment: .bottom) { Circle().fill(Theme.wine).frame(width: 4, height: 4).padding(.bottom, 4) }
                    case .none: EmptyView()
                    }
                }
                .background { if isToday { Drop().stroke(Theme.ink, lineWidth: 7); Drop().stroke(Theme.card, lineWidth: 3.5) } }
                .overlay(alignment: .bottom) { if isNoted { Capsule().fill(mark == .logged ? .white : Theme.accent).frame(width: 12, height: 3).padding(.bottom, mark == .logged ? 5 : 1) } }
                .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
        }
        .buttonStyle(DayButton()).disabled(day > model.today)
        .accessibilityLabel(isToday ? say("{0}, today", Words.atStart(Words.full(day))) : Words.atStart(Words.full(day)))
        .accessibilityValue([mark == .logged ? say("Period") : mark == .expected ? say("Period expected") : mark == .fertile ? say("Fertile, estimated") : nil, isNoted ? say("Has a note") : nil].compactMap { $0 }.joined(separator: Words.comma))
        .accessibilityHint(day > model.today ? "" : mark == .logged ? "Change or delete" : "Add a period")
    }

    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { keys }
            VStack(alignment: .leading, spacing: 4) { keys }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28).padding(.vertical, 12).background(Theme.screen)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var keys: some View {
        key("Period") { Drop().fill(Theme.red) }
        key("Expected") { Drop().fill(Theme.expected).overlay(Drop().stroke(Theme.onExpected.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))) }
        if model.mayShowFertileWindow, model.journal.showsFertileWindow {
            key("Fertile, est.") { Drop().fill(Theme.gold).overlay(Circle().fill(Theme.wine).frame(width: 3, height: 3)) }
        }
        if model.journal.notes != nil { key("Note") { Capsule().fill(Theme.accent).frame(height: 3) } }
    }

    private func key(_ name: String, @ViewBuilder shape: () -> some View) -> some View {
        HStack(spacing: 7) { shape().frame(width: 13, height: 13); Text(say(name)).font(.text(14, .semibold, .footnote)).foregroundStyle(Theme.ink) }
    }

    private var planAround: some View {
        Button { cover = .dates } label: {
            HStack(spacing: 14) {
                if !size.isAccessibilitySize {
                    Image(systemName: "suitcase.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 46, height: 46).background(Theme.magenta, in: .rect(cornerRadius: 15))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Plan around it").font(.text(18, .bold)).foregroundStyle(Theme.ink)
                    Text("Will a trip or a wedding land on your period?").font(.text(15)).foregroundStyle(Theme.soft)
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.soft)
            }
            .padding(14).background(Theme.card, in: .rect(cornerRadius: 24))
        }
        .buttonStyle(.plain).padding(.top, 10)
    }

    /// At most one suggestion at a time, the most useful first.
    @ViewBuilder private func card(_ estimate: Estimate) -> some View {
        if let gap = estimate.suspectedGaps.last {
            suggestion("Was a period missed?", say("{0} days passed between {1} and {2}, so that cycle is left out of your average.", gap.length, Words.short(gap.start), Words.short(gap.nextStart)),
                       yes: "Add it", { sheet = .addMissing(Month(gap.start + gap.length / 2)) },
                       no: "Nothing was missed", { model.change { $0.journal.confirmedGaps.insert(gap.nextStart) } })
        } else if model.journal.periods.count < 3, !model.settings.olderOffered {
            suggestion("Add older periods", "Two or three past periods make the estimates yours, not an average.",
                       yes: "Add older periods", { cover = .older }, no: "Not now", { model.change { $0.settings.olderOffered = true } })
        } else if model.journal.periods.count >= 2, !model.settings.copyOffered, !model.settings.healthOn {
            suggestion("Keep a spare copy", "Your dates are only on this iPhone. If it is lost, they are too, unless you save a copy.",
                       yes: "Save a copy", { copy = CopyFile(model.journal) }, no: "Not now", { model.change { $0.settings.copyOffered = true } })
        }
    }

    private func suggestion(_ title: String, _ text: String, yes: String, _ accept: @escaping () -> Void, no: String, _ decline: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(say(title)).font(.title(20, .headline)).tight(-0.4).foregroundStyle(Theme.ink)
            Text(say(text)).font(.text(16)).foregroundStyle(Theme.soft).fixedSize(horizontal: false, vertical: true)
            Button(say(yes), action: accept).buttonStyle(BigButton()).padding(.top, 6)
            Button(say(no), action: decline).buttonStyle(QuietButton())
        }
        .padding(20).background(Theme.card, in: .rect(cornerRadius: 24))
    }

    private func lookAhead(_ last: Month) -> some View {
        // Very large letters broke "February" and "Look ahead" in two beside each other.
        let isLarge = size.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 12))
        return Button { cover = .pay } label: {
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(say("{0} and later", Words.atStart(Words.month(last.advanced(by: 1))))).font(.text(17, .bold)).foregroundStyle(.white)
                    Text("See the next 12 months").font(.text(14.5)).foregroundStyle(Color(hex: 0xFFD0E4))
                }
                .multilineTextAlignment(.leading)
                if !isLarge { Spacer(minLength: 0) }
                Text("Look ahead").font(.text(16, .bold)).foregroundStyle(Theme.wine)
                    .padding(.horizontal, 18).frame(minHeight: 44).background(Theme.gold, in: .capsule)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 22).padding(.trailing, 16).padding(.vertical, 18).background(Theme.wine, in: .rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }
}

/// Step 9: three ways to bring in past dates.
struct OlderView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var adds = false
    @State private var opensFile = false
    @State private var reading = false
    @State private var message: String?

    var body: some View {
        Page(close: { dismiss() }) {
            Headline("Add older periods", "Two or three past periods make the estimates yours, not an average.")
            VStack(spacing: 12) {
                if model.health.isAvailable { option("heart.fill", "Read from Apple Health", "Many period apps save dates there") { Task { await readHealth() } } }
                option("calendar", "Tap them in", "Pick the first and last day") { adds = true }
                option("doc.text.fill", "Open a saved copy", "A file from your old iPhone") { opensFile = true }
            }
            .padding(.vertical, 24).disabled(reading)
            if let message {
                Note(text: message)
            } else if model.health.isAvailable {
                Note(text: "Apple asks first, and you pick what to share.")
            }
        } bottom: {
            Button(message == nil ? "Skip for now" : "Done") { dismiss() }.buttonStyle(QuietButton())
        }
        .sheet(isPresented: $adds) { AddPeriodSheet().sheetLook(large: true) }
        .fileImporter(isPresented: $opensFile, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { message = model.openCopy(url) }
        }
    }

    private func option(_ symbol: String, _ title: String, _ detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: symbol).font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 50, height: 50).background(Theme.magenta, in: .rect(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 3) {
                    Text(say(title)).font(.title(19, .headline)).tight(-0.4).foregroundStyle(Theme.ink)
                    Text(say(detail)).font(.text(15.5)).foregroundStyle(Theme.soft)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(18).background(Theme.pink, in: .rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }

    private func readHealth() async {
        reading = true
        defer { reading = false }
        do {
            try await model.health.askToRead()
            let count = model.merge(try await model.health.periods(today: model.today))
            message = count > 0 ? AppModel.added(count) : "No new periods were found in Apple Health. If you expected some, check that this app may read them: Health, your picture, Apps."
        } catch {
            message = "Apple Health could not be read. Please try again."
        }
    }
}
