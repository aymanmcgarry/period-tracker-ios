import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var sheet: Sheet?
    @State private var showsSettings = false

    enum Sheet: Identifiable, Hashable {
        case start, ended(Period), fix(Period), first
        var id: Self { self }
    }

    var body: some View {
        let estimate = model.estimate, words = TodayWords(estimate)
        GeometryReader { space in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(Words.full(model.today)).font(.text(17, .semibold)).foregroundStyle(.white)
                        Spacer()
                        CircleButton(symbol: "slider.horizontal.3", label: "Settings", fill: Theme.magentaDeep, ink: .white) { showsSettings = true }
                    }
                    .padding(.horizontal, 28).padding(.top, 8)
                    flower(estimate, side: min(space.size.width - 10, max(230, space.size.height - 330)))
                        .frame(maxWidth: .infinity)
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(words.title).font(.title(33)).tracking(-1).foregroundStyle(.white).accessibilityAddTraits(.isHeader)
                        Text(words.detail).font(.text(18)).foregroundStyle(Theme.onMagenta)
                        if !words.label.isEmpty {
                            Rectangle().fill(Color(hex: 0xF06BAC)).frame(height: 1.5).padding(.top, 14).padding(.bottom, 10)
                            ViewThatFits(in: .horizontal) {
                                HStack { Text(words.label).font(.text(18, .semibold)); Spacer(); Text(words.value).font(.text(18, .bold)) }
                                VStack(alignment: .leading) { Text(words.label).font(.text(18, .semibold)); Text(words.value).font(.text(18, .bold)) }
                            }
                            .foregroundStyle(.white).accessibilityElement(children: .combine)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 28)
                    Button(words.button) { act(words.action) }.buttonStyle(BigButton(.white, Theme.magenta))
                        .padding(.horizontal, 28).padding(.top, 20)
                    Text(words.foot).font(.text(14, .medium, .footnote)).foregroundStyle(Theme.onMagenta).multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity).padding(.horizontal, 28).padding(.vertical, 12)
                }
                .frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Theme.magenta.ignoresSafeArea())
        .sheet(item: $sheet) { sheet in
            Group {
                switch sheet {
                case .start: StartSheet()
                case .ended(let period): EndedSheet(period: period)
                case .fix(let period): EditSheet(period: period)
                case .first: AddPeriodSheet()
                }
            }
            .sheetLook(large: sheet == .first)
        }
        .fullScreenCover(isPresented: $showsSettings) { SettingsView() }
    }

    private func flower(_ estimate: Estimate, side: CGFloat) -> some View {
        ZStack {
            flower(estimate)
            VStack(spacing: 0) {
                if let day = estimate.cycleDay, estimate.moment != .longAgo {
                    Text("\(day)").font(.custom("EpilogueRoman-Bold", fixedSize: side * 0.095)).tracking(-1)
                    Text("day").font(.custom("EpilogueRoman-Bold", fixedSize: side * 0.036))
                }
            }
            .foregroundStyle(.white).frame(width: side * 0.23, height: side * 0.23).background(Theme.magenta, in: .circle)
        }
        .frame(width: side, height: side)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(estimate.cycleDay.map { "Day \($0) of a cycle of about \(estimate.cycleLength) days" } ?? "No dates yet")
    }

    private func flower(_ estimate: Estimate) -> Flower {
        var flower = Flower(estimate)
        flower.colors = model.petals
        return flower
    }

    private func act(_ action: TodayWords.Action) {
        guard let last = model.journal.last else { sheet = .first; return }
        switch action {
        case .start: sheet = .start
        case .fix: sheet = .fix(last)
        case .end:
            let ended = Period(start: last.start, end: model.today)
            if let problem = model.save(ended, replacing: last) { model.alert = problem } else { sheet = .ended(ended) }
        }
    }
}

extension View {
    /// Rounded sheets that are only as tall as they need to be.
    func sheetLook(large: Bool = false) -> some View {
        modifier(SheetLook(large: large))
    }
}

private struct SheetLook: ViewModifier {
    let large: Bool
    @Environment(\.dynamicTypeSize) private var size
    func body(content: Content) -> some View {
        content.presentationDetents(large || size.isAccessibilitySize ? [.large] : [.height(440)])
            .presentationDragIndicator(.visible).presentationCornerRadius(36)
    }
}
