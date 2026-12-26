import SwiftUI

/// Step 17. Opens when someone asks for something in the plan, and once by itself.
struct PayView: View {
    @Environment(AppModel.self) private var model
    @Environment(Unlock.self) private var unlock
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var size
    @State private var showsPrivacy = false
    @State private var settled = false
    var cameByItself = false
    /// Opened from the flower colors, so they come first here.
    var isAboutColors = false
    /// What to open once the plan is on.
    let unlocked: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cyclamen Plus").font(.text(16, .bold)).foregroundStyle(Theme.gold)
                        Text("Plan the year ahead").font(.title(29)).tight(-0.9).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    }
                    Spacer()
                    CircleButton(symbol: "xmark", label: "Close", fill: Color(hex: 0x6B0A40), ink: .white) { dismiss() }
                }
                .padding(.top, 8).padding(.bottom, 14)
                months
                VStack(alignment: .leading, spacing: 12) {
                    if isAboutColors { gain("camera.macro", "One new flower color every month") }
                    gain("calendar", "Every expected date, rougher further out")
                    gain("square.grid.2x2.fill", "Widgets, and patterns in your cycles")
                    gain("chart.bar.fill", "A report after each cycle")
                    if !isAboutColors { gain("camera.macro", "One new flower color every month") }
                }
                .padding(.top, 18)
                if size.isAccessibilitySize { offer.padding(.top, 24) }
            }
            .padding(.horizontal, 28).padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) { if !size.isAccessibilitySize { offer.padding(.horizontal, 28).padding(.top, 10).background(Theme.wine) } }
        .safeAreaPadding(.top, WindowButtons.height)
        .foregroundStyle(.white)
        .background(Theme.wine.ignoresSafeArea())
        .onAppear { model.change { $0.settings.planShown = true } }
        // A tap meant for the screen underneath must not start a payment.
        .task { try? await Task.sleep(for: .seconds(cameByItself ? 1 : 0)); settled = true }
        .task { await unlock.fetchPrice() }
        .onChange(of: model.paid) { _, paid in if paid { unlocked() } }
        .alert(unlock.notice ?? "", isPresented: Binding { unlock.notice != nil } set: { if !$0 { unlock.notice = nil } }) {}
        .fullScreenCover(isPresented: $showsPrivacy) { PrivacyView() }
    }

    private var months: some View {
        let next = model.estimate.nextPeriod, start = Month(model.today).advanced(by: 1)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 8) {
            ForEach(0..<12, id: \.self) { index in
                let month = start.advanced(by: index)
                VStack(spacing: -2) {
                    Flower.whole(isAboutColors ? .newest : .cyclamen)
                    // The next period's date is free, so it is the only one that shows here.
                    Text(next.map { Month($0) == month } ?? false ? Words.short(next!) : Words.atStart(Words.shortMonth(month))).font(.text(14, .bold, .footnote))
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }

    private func gain(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.gold).frame(width: 24).accessibilityHidden(true)
            Text(say(text)).font(.text(16)).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var offer: some View {
        VStack(spacing: 0) {
            if case .ready(let price) = unlock.status {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(price).font(.title(34)).tight(-1)
                    Text("a month").font(.text(18, .bold))
                }
                .accessibilityElement(children: .ignore).accessibilityLabel(say("{0} a month", price))
            }
            payButton.buttonStyle(BigButton(Theme.gold, Theme.wine)).padding(.top, 6)
            Text("Renews every month until you cancel. Logging and privacy stay free.")
                .font(.text(13.5, .semibold, .footnote)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.top, 10)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { firstLinks; lastLinks }
                // Longer languages on a small iPhone.
                Grid(horizontalSpacing: 24, verticalSpacing: 0) { GridRow { firstLinks }; GridRow { lastLinks } }
                VStack(spacing: 0) { firstLinks; lastLinks }
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var payButton: some View {
        switch unlock.status {
        case .ready(let price): Button(say("Subscribe for {0} a month", price)) { if settled { Task { await unlock.pay() } } }
        case .unreachable: Button("Can’t reach the App Store. Try again") { Task { await unlock.fetchPrice() } }
        case .loading, .working: Button {} label: { ProgressView().tint(Theme.wine) }.disabled(true).accessibilityLabel("One moment")
        }
    }

    @ViewBuilder private var firstLinks: some View {
        link("Not now") { dismiss() }
        link("Restore") { Task { await unlock.restore() } }
    }

    @ViewBuilder private var lastLinks: some View {
        link("Terms") { openURL(Links.terms) }
        link("Privacy") { showsPrivacy = true }
    }

    private func link(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(say(name)).font(.text(13.5, .semibold, .footnote)).foregroundStyle(Color(hex: 0xFFD0E4)).padding(.horizontal, 8).frame(minHeight: 44) }
    }
}

/// Step 18. Later months are paler because they are less certain.
struct YearView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let months = (1...12).map { Month(model.today).advanced(by: $0) }
        let ahead = model.estimate.ahead(through: months[11].last)
        let title = months[0].year == months[11].year ? digits(months[0].year) : say("{0} to {1}", months[0].year, months[11].year)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(title).font(.title(33)).tight(-1).accessibilityAddTraits(.isHeader)
                    Spacer()
                    CircleButton(symbol: "xmark", label: "Close", fill: Color(hex: 0x6B0A40), ink: .white) { dismiss() }
                }
                .padding(.top, 8)
                Text(ahead.isEmpty ? "Add your latest period to see the months ahead." : "Expected periods. Paler months are less certain.")
                    .font(.text(16)).foregroundStyle(Color(hex: 0xFFD0E4)).fixedSize(horizontal: false, vertical: true)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 20, alignment: .top), count: 3), spacing: 26) {
                    ForEach(Array(months.enumerated()), id: \.element) { index, month in
                        let starts = ahead.map(\.period.upperBound).filter { Month($0) == month }
                        VStack(alignment: .leading, spacing: 8) {
                            Text(Words.atStart(Words.shortMonth(month)) + (starts.isEmpty ? "" : " " + starts.map { digits($0.parts.day) }.joined(separator: isArabic ? " و " : " & "))).font(.text(15, .bold))
                            dots(month, ahead.map(\.period), strength: 1 - Double(index) * 0.05)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Words.month(month))
                        .accessibilityValue(starts.isEmpty ? say("No period expected to start") : say("Period expected around {0}", starts.map(Words.long).formatted(.list(type: .and).locale(Words.locale))))
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge).padding(.top, 26)
                Text(model.estimate.usesOwnDates ? say("These are estimates from your own cycles. Real dates move, often by several days.")
                    : say("These are estimates from a {0} day cycle. Real dates move, often by several days.", model.estimate.cycleLength))
                    .font(.text(15)).foregroundStyle(Color(hex: 0xFFD0E4)).fixedSize(horizontal: false, vertical: true).padding(.vertical, 28)
            }
            .foregroundStyle(.white).padding(.horizontal, 28)
        }
        .clockCover(Theme.wine)
        .background(Theme.wine.ignoresSafeArea())
    }

    private func dots(_ month: Month, _ periods: [ClosedRange<Day>], strength: Double) -> some View {
        MonthGrid(month: month, rowHeight: 14) { day in
            let on = periods.contains { $0.contains(day) }
            Circle().fill(on ? Color(hex: 0xFF3B4E).opacity(strength) : Color(hex: 0xB5648C)).frame(width: on ? 12 : 4, height: on ? 12 : 4)
        }
    }
}

/// Step 19.
struct PatternsView: View {
    @Environment(AppModel.self) private var model
    @State private var cover: Cover?
    enum Cover: Identifiable { case pay, doctor, reports; var id: Self { self } }

    var body: some View {
        let estimate = model.estimate
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Your patterns").font(.title(31)).tight(-0.9).foregroundStyle(Theme.ink).frame(minHeight: 44).accessibilityAddTraits(.isHeader)
                if !model.paid { locked } else if estimate.used.isEmpty { empty } else { content(estimate) }
            }
            .padding(.horizontal, 28).padding(.top, 8).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .clockCover(Theme.screen)
        .background(Theme.screen.ignoresSafeArea())
        .fullScreenCover(item: $cover) { cover in
            switch cover {
            case .pay: PayView { self.cover = nil }
            case .doctor: DoctorView()
            case .reports: ReportsView()
            }
        }
    }

    private var locked: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How long your cycles and periods really are, how much they vary, and a report after each cycle.")
                .font(.text(18)).foregroundStyle(Theme.soft)
            Flower.plain.frame(maxWidth: 200).frame(maxWidth: .infinity).padding(.vertical, 8)
            Button("See my patterns") { cover = .pay }.buttonStyle(BigButton(Theme.wine))
            Text("Part of Cyclamen Plus. Your dates stay free to see and change in Calendar.").font(.text(15)).foregroundStyle(Theme.soft)
            if !model.journal.periods.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Seeing a doctor?").font(.title(20, .headline)).tight(-0.4).foregroundStyle(Theme.ink)
                    Text("Your dates on one clean page, free to share or print.").font(.text(16)).foregroundStyle(Theme.soft)
                    Button("Page for my doctor") { cover = .doctor }.buttonStyle(BigButton()).padding(.top, 6)
                }
                .padding(20).background(Theme.card, in: .rect(cornerRadius: 24)).padding(.top, 6)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 14) {
            Note(title: "Log two periods first", text: "Then you’ll see how long your cycles run. You can add past ones in Calendar.")
            if !model.journal.periods.isEmpty { Button("Page for my doctor") { cover = .doctor }.buttonStyle(BigButton(Theme.wine)) }
        }
    }

    @ViewBuilder private func content(_ estimate: Estimate) -> some View {
        if let report = model.reports.first {
            ReportCard(report: report, title: "Your last cycle")
                .onAppear { model.change { $0.settings.reportSeen = report.start } }
            if model.reports.count > 1 { Button(say("All {0} cycle reports", model.reports.count)) { cover = .reports }.buttonStyle(QuietButton()) }
        }
        let shortest = estimate.shortest!, longest = estimate.longest!, recent = Array(estimate.used.suffix(5))
        HStack(spacing: 10) {
            stat(shortest == longest ? digits(shortest) : "\(digits(shortest))–\(digits(longest))", "days, cycle")
            stat(digits(estimate.periodDays), estimate.periodDays == 1 ? "day, period" : "days, period")
        }
        VStack(alignment: .leading, spacing: 14) {
            Text(recent.count == 1 ? say("Your last cycle, in days") : say("Your last {0} cycles, in days", recent.count)).font(.text(17, .bold))
            ForEach(recent, id: \.start) { cycle in
                HStack(spacing: 12) {
                    Text(Words.atStart(Words.shortMonth(Month(cycle.start)))).font(.text(16, .semibold)).frame(minWidth: 36, alignment: .leading)
                    GeometryReader { space in
                        let width = space.size.width * CGFloat(cycle.length) / CGFloat(longest)
                        Rectangle().fill(Color(hex: 0xFF8FC0)).overlay(alignment: .leading) {
                            Theme.red.frame(width: width * CGFloat(cycle.periodDays ?? estimate.periodDays) / CGFloat(cycle.length))
                        }
                        .frame(width: width).clipShape(.capsule)
                    }
                    .frame(height: 26)
                    Text(digits(cycle.length)).font(.text(17, .bold)).frame(minWidth: 26, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Words.atStart(Words.month(Month(cycle.start))) + Words.comma + Words.days(cycle.length))
            }
            Text("Red is your period.").font(.text(14, .medium, .footnote)).foregroundStyle(Theme.soft)
        }
        .foregroundStyle(Theme.ink).padding(18).background(Theme.card, in: .rect(cornerRadius: 26))
        Note(text: advice(estimate, shortest, longest))
        Button("Page for my doctor") { cover = .doctor }.buttonStyle(BigButton(Theme.wine))
    }

    private func advice(_ estimate: Estimate, _ shortest: Int, _ longest: Int) -> String {
        if shortest < 24 || longest > 38 || estimate.periodDays > 8 { return "It may help to talk with a doctor." }
        if estimate.used.count < 3 { return "A few more cycles will make this clearer." }
        return estimate.extraDays == 0 ? "Your cycles are close in length, so your estimates are steadier." : "Your cycles vary in length, so your estimates are rougher."
    }

    private func stat(_ number: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(number).font(.title(30)).tight(-0.9).foregroundStyle(Theme.accent)
            Text(say(name)).font(.text(14.5, .semibold, .subheadline)).foregroundStyle(Theme.soft)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16).background(Theme.card, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }
}
