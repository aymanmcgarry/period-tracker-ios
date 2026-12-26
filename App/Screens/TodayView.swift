import StoreKit
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var sheet: Sheet?
    @State private var showsSettings = false
    @State private var showsPlan = false
    @Environment(Unlock.self) private var unlock
    @Environment(Lock.self) private var lock
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    @State private var justEnded = false
    /// A start saved a moment ago, which one tap takes back.
    @State private var justStarted: Period?
    let justOpened: Bool

    enum Sheet: Identifiable, Hashable {
        case start, ended(Period), fix(Period), first, note
        var id: Self { self }
    }

    var body: some View {
        let estimate = model.estimate, words = TodayWords(estimate)
        GeometryReader { space in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(Words.atStart(Words.full(model.today))).font(.text(17, .semibold)).foregroundStyle(.white)
                        Spacer()
                        CircleButton(symbol: "slider.horizontal.3", label: "Settings", fill: Theme.magentaDeep, ink: .white) { showsSettings = true }
                    }
                    .padding(.horizontal, 28).padding(.top, 8)
                    flower(estimate, side: min(space.size.width - 10, max(200, space.size.height - 378)))
                        .frame(maxWidth: .infinity)
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(words.title).font(.title(33)).tight(-1).foregroundStyle(.white).accessibilityAddTraits(.isHeader)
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
                    if !model.journal.periods.isEmpty {
                        let isNoted = model.journal.note(on: model.today) != nil
                        Button { sheet = .note } label: {
                            Label("How was today?", systemImage: isNoted ? "checkmark.circle.fill" : "plus.circle.fill")
                        }
                        .buttonStyle(QuietButton(ink: .white)).padding(.horizontal, 28).padding(.top, 4)
                        .accessibilityValue(isNoted ? "Saved" : "")
                    }
                    if let started = justStarted, started == model.journal.last {
                        undo(started)
                    } else {
                        Text(words.foot).font(.text(14, .medium, .footnote)).foregroundStyle(Theme.onMagenta).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).padding(.horizontal, 28).padding(.top, 4).padding(.bottom, 12)
                    }
                }
                .frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaPadding(.top, WindowButtons.height)
        .background(Theme.magenta.ignoresSafeArea())
        .sheet(item: $sheet, onDismiss: askForRating) { sheet in
            Group {
                switch sheet {
                case .start: StartSheet { justStarted = $0 }
                case .ended(let period): EndedSheet(period: period).onAppear { justEnded = true }
                case .fix(let period): EditSheet(period: period)
                case .first: AddPeriodSheet()
                case .note: NoteSheet(day: model.today, note: model.journal.note(on: model.today))
                }
            }
            .sheetLook(large: sheet == .first, height: sheet == .note ? 610 : 440)
        }
        .fullScreenCover(isPresented: $showsSettings) { SettingsView() }
        .fullScreenCover(isPresented: $showsPlan) { PayView(cameByItself: true) { showsPlan = false } }
        .onDisappear { justStarted = nil }
        .onChange(of: phase) { if phase == .background { justStarted = nil } }
        .task(id: justStarted) { if (try? await Task.sleep(for: .seconds(120))) != nil { justStarted = nil } }
        .task(id: phase == .active && !lock.isLocked) { if phase == .active, !lock.isLocked { await showPlanOnce() } }
    }

    private func undo(_ started: Period) -> some View {
        Button { justStarted = nil; model.delete(started) } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { undoWords }
                VStack(spacing: 2) { undoWords }
            }
            .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain).padding(.horizontal, 28).accessibilityElement(children: .ignore)
        .accessibilityLabel(say("Undo")).accessibilityHint(say("Tapped by mistake?")).accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var undoWords: some View {
        Text("Tapped by mistake?").font(.text(14, .medium, .footnote))
        Text("Undo").font(.text(15, .bold, .footnote)).underline()
    }

    /// Only after the "Saved" page, so never in setup, on opening, or near the price.
    private func askForRating() {
        guard justEnded else { return }
        justEnded = false
        guard model.mayAskForRating, !showsPlan else { return }
        model.change { $0.settings.ratingAsked = model.today }
        requestReview()
    }

    private func flower(_ estimate: Estimate, side: CGFloat) -> some View {
        ZStack {
            flower(estimate)
            VStack(spacing: 0) {
                if let day = estimate.cycleDay, estimate.moment != .longAgo {
                    Text(digits(day)).font(.fixedTitle(side * 0.095)).tight(-1)
                    Text("day").font(.fixedTitle(side * 0.036)).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(.white).frame(width: side * 0.23, height: side * 0.23).background(Theme.magenta, in: .circle)
        }
        .frame(width: side, height: side)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(estimate.cycleDay.map { say("Day {0} of a cycle of about {1} days", $0, estimate.cycleLength) } ?? say("No dates yet"))
    }

    private func flower(_ estimate: Estimate) -> Flower {
        var flower = Flower(estimate)
        flower.colors = model.settings.petals ?? .cyclamen
        return flower
    }

    /// Once ever. If the price isn't there within a moment, it waits for another visit rather than get in the way.
    private func showPlanOnce() async {
        model.noteVisit()
        for _ in 0..<4 {
            guard (try? await Task.sleep(for: .seconds(0.4))) != nil, justOpened, model.mayShowPlan, sheet == nil, !showsSettings, model.alert == nil else { return }
            if case .ready = unlock.status { showsPlan = true; return }
        }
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
    func sheetLook(large: Bool = false, height: CGFloat = 440) -> some View {
        modifier(SheetLook(large: large, height: height))
    }
}

private struct SheetLook: ViewModifier {
    let large: Bool, height: CGFloat
    @Environment(\.dynamicTypeSize) private var size
    func body(content: Content) -> some View {
        content.presentationDetents(large || size.isAccessibilitySize ? [.large] : [.height(height)])
            .presentationDragIndicator(.visible).presentationCornerRadius(36)
    }
}
