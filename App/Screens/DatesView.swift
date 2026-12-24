import SwiftUI

/// Step 26. Tap the days of a trip or a wedding, see whether a period is expected then, and the nearest dates that look clear.
struct DatesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var picked = PickedDays()
    @State private var shown: Month
    @State private var pays = false

    init(today: Day) { _shown = State(initialValue: Month(today)) }

    /// Free covers the same months as the calendar.
    private var last: Month { model.paid ? max(Month(model.today).advanced(by: 12), model.estimate.freeThrough) : model.estimate.freeThrough }
    private var dates: ClosedRange<Day>? { picked.start.map { $0...(picked.end ?? $0) } }

    var body: some View {
        let estimate = model.estimate, marks = estimate.marks(in: shown.first...shown.last)
        Page(fill: Theme.screen, chip: Theme.card, title: "Plan around it", close: { dismiss() }) {
            Text("Tap the first and last day of a trip, a wedding or anything else.").font(.text(16)).foregroundStyle(Theme.soft)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(Words.atStart(Words.monthAndYear(shown))).font(.title(20, .headline)).tracking(-0.4).foregroundStyle(Theme.ink)
                    Spacer()
                    CircleButton(symbol: "chevron.left", label: "Month before") { shown = shown.advanced(by: -1) }
                        .disabled(shown <= Month(model.today)).opacity(shown <= Month(model.today) ? 0.35 : 1)
                    CircleButton(symbol: "chevron.right", label: "Month after") { if shown < last { shown = shown.advanced(by: 1) } else if !model.paid { pays = true } }
                        .disabled(shown >= last && model.paid).opacity(shown >= last && model.paid ? 0.35 : 1)
                }
                WeekdayRow()
                MonthGrid(month: shown, rowHeight: 44) { cell($0, marks[$0] ?? Estimate.Mark.none) }.frame(minHeight: 264, alignment: .top)
            }
            .padding(16).background(Theme.card, in: .rect(cornerRadius: 26)).padding(.top, 14).padding(.horizontal, -10)
            if let dates { result(dates, estimate).padding(.top, 14).padding(.horizontal, -10) }
        } bottom: { EmptyView() }
        .fullScreenCover(isPresented: $pays) { PayView { pays = false } }
    }

    private func cell(_ day: Day, _ mark: Estimate.Mark) -> some View {
        let on = dates?.contains(day) ?? false, isPeriod = mark == .logged || mark == .expected
        return Button { picked.tap(day) } label: {
            Text("\(day.parts.day)").font(.text(17, .bold)).foregroundStyle(on ? .white : isPeriod ? Theme.onExpected : day < model.today ? Theme.soft.opacity(0.6) : Theme.ink)
                .frame(width: 37, height: 37)
                .background { if on { Circle().fill(Theme.wine) } }
                .background { if isPeriod { Drop().fill(Theme.expected).overlay(Drop().stroke(Theme.onExpected.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))) } }
                .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect)
        }
        .buttonStyle(.plain).disabled(day < model.today)
        .accessibilityLabel(Words.atStart(Words.full(day))).accessibilityValue(isPeriod ? "Period expected" : "").accessibilityAddTraits(on ? .isSelected : [])
    }

    private func result(_ dates: ClosedRange<Day>, _ estimate: Estimate) -> some View {
        let words = DatesWords(estimate.check(dates))
        let clear = words.offersOthers ? estimate.clearDates(near: dates, through: last.last) : []
        return VStack(alignment: .leading, spacing: 8) {
            Text(Words.range(dates)).font(.text(16, .bold)).foregroundStyle(Theme.accent)
            Text(words.title).font(.title(26)).tracking(-0.7).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            Text(words.detail).font(.text(16.5)).foregroundStyle(Theme.soft)
            if !clear.isEmpty {
                Text("Nearest dates that look clear").font(.text(16, .bold)).foregroundStyle(Theme.ink).padding(.top, 6)
                ForEach(clear, id: \.self) { other in
                    Button(Words.range(other)) { picked = PickedDays(start: other.lowerBound, end: other.upperBound); shown = Month(other.lowerBound) }
                        .buttonStyle(BigButton(Theme.wine))
                }
            }
            Text("An estimate. Cycles shift.").font(.text(14.5, .semibold, .footnote)).foregroundStyle(Theme.soft).padding(.top, 4)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading).padding(20).background(Theme.card, in: .rect(cornerRadius: 26))
    }
}
