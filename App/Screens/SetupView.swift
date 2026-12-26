import SwiftUI

/// Steps 1 to 4. The answers so far are kept, but no period is logged until the last one.
struct SetupView: View {
    @Environment(AppModel.self) private var model
    @State private var answers: SetupAnswers
    @State private var picked: PickedDays
    @State private var problem: String?

    init(_ answers: SetupAnswers) {
        _answers = State(initialValue: answers)
        _picked = State(initialValue: PickedDays(start: answers.start, end: answers.end))
    }

    var body: some View {
        screen
            .onChange(of: picked) { answers.start = picked.start; answers.end = picked.end }
            .onChange(of: answers) { if !model.settings.finishedSetup { model.change { $0.setup = answers } } }
    }

    @ViewBuilder private var screen: some View {
        switch answers.step {
        case .open: open
        case .dates: dates
        case .length: usualLength
        case .fertile: if model.mayShowFertileWindow { fertile } else { usualLength }
        }
    }

    private var open: some View {
        GeometryReader { space in
            let side = min(space.size.width * 1.43, space.size.height * 0.78)
            ZStack(alignment: .bottom) {
                Theme.magenta.ignoresSafeArea()
                Flower.plain.frame(width: side, height: side).position(x: space.size.width / 2, y: space.size.height * 0.28)
                VStack(alignment: .leading, spacing: 16) {
                    Text("Know where you are in your cycle").font(.title(39, .largeTitle)).tight(-1.3).foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)
                    Text("Log two dates a month. Everything stays on this iPhone.").font(.text(18)).foregroundStyle(Theme.onMagenta)
                    Button("Add my last period") { answers.step = .dates }.buttonStyle(BigButton(.white, Theme.magenta)).padding(.top, 34)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28).padding(.bottom, 16).padding(.top, 24)
                .background(alignment: .bottom) {
                    // Only shows at very large text sizes, where words would sit on the petals.
                    LinearGradient(colors: [Theme.magenta.opacity(0), Theme.magenta, Theme.magenta], startPoint: .top, endPoint: .init(x: 0.5, y: 0.16)).ignoresSafeArea()
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var dates: some View {
        Page(label: "Back", title: "Your last period", close: { answers.step = .open }) {
            PeriodPicker(picked: $picked, latest: model.today).padding(.top, 20)
            Problem(text: problem).padding(.top, 12)
        } bottom: {
            Button("Save") { next(open: false) }.buttonStyle(BigButton()).disabled(picked.end == nil)
            Button("It hasn’t ended yet") { next(open: true) }.buttonStyle(QuietButton()).disabled(picked.start == nil).opacity(picked.start == nil ? 0.4 : 1)
        }
        .onChange(of: picked) { problem = nil }
    }

    private func next(open: Bool) {
        guard let start = picked.start else { return }
        if open, model.today - start >= Estimate.openPeriodDays {
            problem = "That was over two weeks ago. Tap its last day too."
            return
        }
        answers.stillGoing = open
        problem = Journal().problem(with: Period(start: start, end: open ? nil : picked.end), today: model.today).map(Words.problem)
        if problem == nil { answers.step = .length }
    }

    private var usualLength: some View {
        Page(symbol: "chevron.backward", label: "Back", leading: true, close: { answers.step = .dates }) {
            Headline("How long is your cycle, usually?", "From the first day of one period to the first day of the next.")
            HStack {
                CircleButton(symbol: "minus", label: "Shorter", size: 64) { answers.length = max(20, answers.length - 1) }
                Spacer()
                VStack(spacing: 0) {
                    Text(digits(answers.length)).font(.title(104, .largeTitle)).tight(-5).foregroundStyle(Theme.accent).contentTransition(.numericText())
                    Text("days").font(.text(18, .semibold)).foregroundStyle(Theme.ink)
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                Spacer()
                CircleButton(symbol: "plus", label: "Longer", size: 64) { answers.length = min(60, answers.length + 1) }
            }
            .padding(.vertical, 44)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Usual cycle length").accessibilityValue(Words.days(answers.length))
            .accessibilityAdjustableAction { answers.length = min(60, max(20, answers.length + ($0 == .increment ? 1 : -1))) }
            Text("After two periods, the app uses your own dates instead.").font(.text(16.5)).foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading).padding(18).background(Theme.pink, in: .rect(cornerRadius: 20))
        } bottom: {
            Button("Continue") { answers.knowsLength = true; afterLength() }.buttonStyle(BigButton())
            Button("I’m not sure") { answers.knowsLength = false; afterLength() }.buttonStyle(QuietButton())
        }
    }

    private func afterLength() { if model.mayShowFertileWindow { answers.step = .fertile } else { finish() } }

    private var fertile: some View {
        Page(symbol: "chevron.backward", label: "Back", leading: true, close: { answers.step = .length }) {
            Headline("Show your fertile window?")
            VStack(spacing: 12) {
                choice("Yes, show it", "Six estimated days between two periods", true)
                choice("No, just my period", "You can change this later", false)
            }
            .padding(.vertical, 24)
            Note(title: "It is an estimate", text: "It comes from your dates alone. Bodies vary, so don’t use it to prevent pregnancy.")
        } bottom: {
            Button("Show my cycle", action: finish).buttonStyle(BigButton())
        }
    }

    private func choice(_ title: String, _ detail: String, _ value: Bool) -> some View {
        let on = answers.showsFertile == value
        return Button { answers.showsFertile = value } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(say(title)).font(.title(21, .headline)).tight(-0.4)
                    Text(say(detail)).font(.text(16))
                }
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 28)).foregroundStyle(on ? .white : Theme.accent)
            }
            .padding(20).foregroundStyle(on ? .white : Theme.ink)
            .background(on ? Theme.magenta : Theme.pink, in: .rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func finish() {
        guard let start = picked.start else { return }
        let period = Period(start: start, end: answers.stillGoing ? nil : picked.end)
        model.change {
            $0.journal.usualLength = answers.knowsLength ? Estimate.defaultLength : nil
            $0.journal.showsFertileWindow = answers.showsFertile
            $0.settings.finishedSetup = true
            $0.setup = nil
        }
        model.save(period)
    }
}

struct PickedDays: Equatable {
    var start: Day?
    var end: Day?

    /// First tap is the first day, second tap the last day, a third starts over.
    mutating func tap(_ day: Day) {
        if let first = start, end == nil, day >= first { end = day } else { start = day; end = nil }
    }
}

/// A month to tap the first and last day in.
struct PeriodPicker: View {
    @Binding var picked: PickedDays
    let latest: Day
    /// Already logged, so they show paler.
    var logged: [Period] = []
    @State private var shown: Month
    @Environment(\.isShort) private var isShort
    @Environment(\.dynamicTypeSize) private var textSize

    init(picked: Binding<PickedDays>, latest: Day, logged: [Period] = [], month: Month? = nil) {
        _picked = picked; self.latest = latest; self.logged = logged
        _shown = State(initialValue: month ?? Month(picked.wrappedValue.start ?? latest))
    }

    var body: some View {
        // A little closer together on the smallest screens, or the button covers the foot of the last line.
        VStack(alignment: .leading, spacing: isShort ? 8 : 12) {
            HStack {
                Text(Words.atStart(Words.monthAndYear(shown))).font(.title(20, .headline)).tight(-0.4).foregroundStyle(Theme.ink)
                Spacer()
                CircleButton(symbol: "chevron.backward", label: "Month before") { shown = shown.advanced(by: -1) }
                CircleButton(symbol: "chevron.forward", label: "Month after") { shown = shown.advanced(by: 1) }
                    .disabled(shown >= Month(latest)).opacity(shown >= Month(latest) ? 0.35 : 1)
            }
            WeekdayRow()
            MonthGrid(month: shown, rowHeight: 44, cell: cell).frame(minHeight: isShort ? 220 : 264, alignment: .top)
            // Side by side when there is little height, so the next step is never hidden under the buttons.
            let fields = isShort && !textSize.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: 10)) : AnyLayout(VStackLayout(spacing: 12))
            fields {
                Field(label: "Started", value: picked.start.map(Words.medium) ?? "Tap the first day", isSet: picked.start != nil, isStacked: isShort)
                Field(label: "Ended", value: picked.end.map(Words.medium) ?? (picked.start == nil ? "Then the last day" : "Tap the last day"), isSet: picked.end != nil, isStacked: isShort)
            }
            if let start = picked.start, let end = picked.end {
                Text(Words.days(end - start + 1)).font(.text(16, .semibold)).foregroundStyle(Theme.soft).frame(maxWidth: .infinity)
            }
        }
    }

    private func cell(_ day: Day) -> some View {
        let on = picked.start.map { $0 <= day && day <= (picked.end ?? $0) } ?? false
        let isLogged = logged.contains { $0.start <= day && day <= ($0.end ?? latest) }
        return Button { picked.tap(day) } label: {
            Text(digits(day.parts.day)).font(.text(17, .bold)).foregroundStyle(on ? .white : isLogged ? Theme.onExpected : day <= latest ? Theme.ink : Theme.soft.opacity(0.6))
                .frame(width: 39, height: 39).background(on ? Theme.red : isLogged ? Theme.expected : .clear, in: .circle)
                .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
        }
        .buttonStyle(.plain).disabled(day > latest)
        .accessibilityLabel(Words.atStart(Words.full(day))).accessibilityValue(isLogged ? "Already logged" : "").accessibilityAddTraits(on ? .isSelected : [])
    }
}
