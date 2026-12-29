import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(Lock.self) private var lock
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            #if DEBUG
            if Demo.showsWidgets { WidgetGallery() } else { screens }
            #else
            screens
            #endif
        }
        .alert(model.alert ?? "", isPresented: Binding { model.alert != nil } set: { if !$0 { model.alert = nil } }) {}
        .onAppear {
            if model.settings.locked { lock.lock() }
            model.updateReminder()
        }
        .onChange(of: phase) { _, phase in
            guard model.settings.locked else { if phase == .active { model.refreshDay() }; return }
            switch phase {
            case .active:
                model.refreshDay()
                lock.cover(false)
                Task { await lock.unlockIfJustOpened() }
            case .inactive: lock.cover(true)
            case .background: lock.lock()
            @unknown default: break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in model.refreshDay() }
    }

    @ViewBuilder private var screens: some View {
        if model.cannotRead {
            Page(symbol: "arrow.clockwise", label: "Try again", close: model.load) {
                Headline("Your dates would not open", "Nothing has been deleted. Restart your iPhone and try again.")
            } bottom: {
                Button("Try again", action: model.load).buttonStyle(BigButton())
            }
        } else if model.settings.finishedSetup {
            MainView()
        } else {
            SetupView(model.saved.setup ?? SetupAnswers())
        }
    }
}

struct MainView: View {
    enum Tab: CaseIterable { case today, calendar, patterns }
    @Environment(AppModel.self) private var model
    @State private var tab = Tab.today
    @State private var offersReminder = false
    @State private var explainsWidgets = false
    /// Until they go anywhere else in the app.
    @State private var justOpened = true
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            switch tab {
            case .today: TodayView(justOpened: justOpened && !offersReminder && !explainsWidgets)
            case .calendar: CalendarView(isCovered: offersReminder)
            case .patterns: PatternsView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) { bar }
        .fullScreenCover(isPresented: $offersReminder) { ReminderOffer() }
        .onOpenURL { _ in
            // A tap on a widget without a plan.
            if !model.paid, !offersReminder { explainsWidgets = true }
        }
        .fullScreenCover(isPresented: $explainsWidgets) { PayView { explainsWidgets = false } }
        .onChange(of: phase) { _, phase in if phase == .background { justOpened = true } }
        .onChange(of: tab) {
            justOpened = false
            // Offered once, after they have seen their answer and move on.
            if !model.settings.reminderOffered, !model.settings.reminderOn { offersReminder = true }
        }
    }

    private var bar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { item in
                let (name, symbol) = switch item {
                case .today: ("Today", "sun.max")
                case .calendar: ("Calendar", "calendar")
                case .patterns: ("Patterns", "clock.arrow.circlepath")
                }
                Button { tab = item } label: {
                    VStack(spacing: 4) {
                        Image(systemName: symbol).font(.system(size: 21, weight: .semibold)).frame(height: 24)
                            .overlay(alignment: .topTrailing) {
                                if item == .patterns, model.hasNewReport { Circle().fill(Theme.gold).frame(width: 9, height: 9).offset(x: isArabic ? -6 : 6, y: -2) }
                            }
                        Text(say(name)).font(.text(12, .bold, .caption))
                    }
                    .frame(maxWidth: .infinity, minHeight: 50).contentShape(.rect)
                    .foregroundStyle(tab == .today ? item == tab ? .white : Color(hex: 0xFFC8E0) : item == tab ? Theme.accent : Theme.soft)
                }
                .buttonStyle(.plain)
                .accessibilityValue(item == .patterns && model.hasNewReport ? "New cycle report" : "")
                .accessibilityAddTraits(item == tab ? [.isSelected, .isButton] : .isButton)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.top, 8).padding(.horizontal, 20)
        .background(ground.ignoresSafeArea(edges: [.bottom, .horizontal]))
    }

    private var ground: Color { tab == .today ? Theme.magentaDeep : Theme.card }
}
