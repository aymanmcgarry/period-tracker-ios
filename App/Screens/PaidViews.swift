import SwiftUI

/// Step 17. Opens only when someone asks for a paid thing.
struct PayView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showsPrivacy = false
    /// What to open once it is paid.
    let unlocked: () -> Void

    var body: some View {
        let estimate = model.estimate, start = Month(model.today).advanced(by: 1)
        GeometryReader { space in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top) {
                        Text("See the next 12 months").font(.title(33)).tracking(-1.1).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        Spacer()
                        CircleButton(symbol: "xmark", label: "Close", fill: Color(hex: 0x6B0A40), ink: .white) { dismiss() }
                    }
                    .padding(.top, 8).padding(.bottom, 14)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 6) {
                        ForEach(0..<12, id: \.self) { index in
                            let month = start.advanced(by: index)
                            // The next period's date is free, so it is the only one that shows here.
                            let isFree = estimate.nextPeriod.map { Month($0) == month } ?? false
                            VStack(spacing: -2) {
                                Flower.plain.frame(maxHeight: max(64, (space.size.height - 420) / 4))
                                Text(isFree ? Words.short(estimate.nextPeriod!) : Words.shortMonth(month)).font(.text(14, .bold, .footnote))
                            }
                        }
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .accessibilityHidden(true)
                    Spacer(minLength: 14)
                    Text("Every expected period with its date, plus widgets, patterns and a doctor page. Later dates are rougher.")
                        .font(.text(16)).foregroundStyle(Color(hex: 0xFFD0E4)).fixedSize(horizontal: false, vertical: true)
                    Button { Task { await purchases.buy() } } label: {
                        if purchases.busy { ProgressView().tint(Theme.wine) } else {
                            Text(purchases.product.map { "Unlock for \($0.displayPrice), once" } ?? (purchases.couldNotLoad ? "Price unavailable" : "Loading the price"))
                        }
                    }
                    .buttonStyle(BigButton(Theme.gold, Theme.wine)).disabled(purchases.product == nil || purchases.busy).padding(.top, 16)
                    if purchases.couldNotLoad {
                        Button("The App Store can’t be reached. Try again") { Task { await purchases.load() } }.buttonStyle(QuietButton(ink: .white))
                    }
                    Text("No subscription. Tracking stays free.").font(.text(13.5, .semibold, .footnote)).frame(maxWidth: .infinity).padding(.top, 10)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { links }
                        VStack(spacing: 0) { links }
                    }
                    .frame(maxWidth: .infinity)
                }
                .foregroundStyle(.white).padding(.horizontal, 28).padding(.bottom, 6).frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Theme.wine.ignoresSafeArea())
        .task { await purchases.load() }
        .onChange(of: model.paid) { _, paid in if paid { unlocked() } }
        .alert(purchases.message ?? "", isPresented: Binding { purchases.message != nil } set: { if !$0 { purchases.message = nil } }) {}
        .fullScreenCover(isPresented: $showsPrivacy) { PrivacyView() }
    }

    @ViewBuilder private var links: some View {
        link("Not now") { dismiss() }
        link("Restore") { Task { await purchases.restore() } }
        link("Terms") { openURL(URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) }
        link("Privacy") { showsPrivacy = true }
    }

    private func link(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(name).font(.text(13.5, .semibold, .footnote)).foregroundStyle(Color(hex: 0xFFD0E4)).padding(.horizontal, 8).frame(minHeight: 44) }
    }
}

/// Step 18. Later months are paler because they are less certain.
struct YearView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let months = (1...12).map { Month(model.today).advanced(by: $0) }
        let ahead = model.estimate.ahead(through: months[11].last)
        let title = months[0].year == months[11].year ? String(months[0].year) : "\(months[0].year) to \(months[11].year)"
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(title).font(.title(33)).tracking(-1).accessibilityAddTraits(.isHeader)
                    Spacer()
                    CircleButton(symbol: "xmark", label: "Close", fill: Color(hex: 0x6B0A40), ink: .white) { dismiss() }
                }
                .padding(.top, 8)
                Text(ahead.isEmpty ? "Add your latest period to see the months ahead." : "Expected periods. Paler months are less certain.")
                    .font(.text(16)).foregroundStyle(Color(hex: 0xFFD0E4)).fixedSize(horizontal: false, vertical: true)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 20, alignment: .top), count: 3), spacing: 26) {
                    ForEach(Array(months.enumerated()), id: \.element) { index, month in
                        let starts = ahead.map(\.period.lowerBound).filter { Month($0) == month }
                        VStack(alignment: .leading, spacing: 8) {
                            Text(Words.shortMonth(month) + (starts.isEmpty ? "" : " " + starts.map { String($0.parts.day) }.joined(separator: " & "))).font(.text(15, .bold))
                            dots(month, ahead.map(\.period), strength: 1 - Double(index) * 0.05)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Words.month(month))
                        .accessibilityValue(starts.isEmpty ? "No period expected to start" : "Period expected around " + starts.map(Words.long).joined(separator: " and "))
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge).padding(.top, 26)
                Text("These are estimates from \(model.estimate.usesOwnDates ? "your own cycles" : "a \(model.estimate.cycleLength) day cycle"). Real dates move, often by several days.")
                    .font(.text(15)).foregroundStyle(Color(hex: 0xFFD0E4)).fixedSize(horizontal: false, vertical: true).padding(.vertical, 28)
            }
            .foregroundStyle(.white).padding(.horizontal, 28)
        }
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
    enum Cover: Identifiable { case pay, doctor; var id: Self { self } }

    var body: some View {
        let estimate = model.estimate
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Your patterns").font(.title(31)).tracking(-0.9).foregroundStyle(Theme.ink).frame(minHeight: 44).accessibilityAddTraits(.isHeader)
                if !model.paid { locked } else if estimate.used.isEmpty { empty } else { content(estimate) }
            }
            .padding(.horizontal, 28).padding(.top, 8).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.screen.ignoresSafeArea())
        .fullScreenCover(item: $cover) { cover in
            switch cover {
            case .pay: PayView { self.cover = nil }
            case .doctor: DoctorView()
            }
        }
    }

    private var locked: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How long your cycles and periods really are, how much they vary, and one clean page to show a doctor.")
                .font(.text(18)).foregroundStyle(Theme.soft)
            Flower.plain.frame(maxWidth: 260).frame(maxWidth: .infinity).padding(.vertical, 8)
            Button("See my patterns") { cover = .pay }.buttonStyle(BigButton(Theme.wine))
            Text("Part of the one-time unlock. Your dates stay free to see and change in Calendar.").font(.text(15)).foregroundStyle(Theme.soft)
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
        let shortest = estimate.shortest!, longest = estimate.longest!, recent = Array(estimate.used.suffix(5))
        HStack(spacing: 10) {
            stat(shortest == longest ? "\(shortest)" : "\(shortest)–\(longest)", "days, cycle")
            stat("\(estimate.periodDays)", estimate.periodDays == 1 ? "day, period" : "days, period")
        }
        VStack(alignment: .leading, spacing: 14) {
            Text(recent.count == 1 ? "Your last cycle, in days" : "Your last \(recent.count) cycles, in days").font(.text(17, .bold))
            ForEach(recent, id: \.start) { cycle in
                HStack(spacing: 12) {
                    Text(Words.shortMonth(Month(cycle.start))).font(.text(16, .semibold)).frame(minWidth: 36, alignment: .leading)
                    GeometryReader { space in
                        let width = space.size.width * CGFloat(cycle.length) / CGFloat(longest)
                        Rectangle().fill(Color(hex: 0xFF8FC0)).overlay(alignment: .leading) {
                            Theme.red.frame(width: width * CGFloat(cycle.periodDays ?? estimate.periodDays) / CGFloat(cycle.length))
                        }
                        .frame(width: width).clipShape(.capsule)
                    }
                    .frame(height: 26)
                    Text("\(cycle.length)").font(.text(17, .bold)).frame(minWidth: 26, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Words.month(Month(cycle.start))), \(Words.days(cycle.length))")
            }
            Text("Red is your period.").font(.text(14, .medium, .footnote)).foregroundStyle(Theme.soft)
        }
        .foregroundStyle(Theme.ink).padding(18).background(Theme.card, in: .rect(cornerRadius: 26))
        Note(text: advice(estimate, shortest, longest))
        Button("Page for my doctor") { cover = .doctor }.buttonStyle(BigButton(Theme.wine))
    }

    private func advice(_ estimate: Estimate, _ shortest: Int, _ longest: Int) -> String {
        if shortest < 21 || longest > 35 { return "Cycles under 21 or over 35 days are worth telling a doctor." }
        if estimate.periodDays > 7 { return "Periods over 7 days are worth telling a doctor." }
        if estimate.used.count < 3 { return "A few more cycles will make this clearer." }
        return estimate.extraDays == 0 ? "Your cycles are close in length, so your estimates are steadier." : "Your cycles vary in length, so your estimates are rougher."
    }

    private func stat(_ number: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(number).font(.title(30)).tracking(-0.9).foregroundStyle(Theme.accent)
            Text(name).font(.text(14.5, .semibold, .subheadline)).foregroundStyle(Theme.soft)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16).background(Theme.card, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }
}
