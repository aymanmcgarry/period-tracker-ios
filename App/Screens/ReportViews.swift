import SwiftUI

/// One finished cycle next to the person's own earlier ones. Made on the phone.
struct ReportCard: View {
    let report: CycleReport
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                ZStack {
                    flower
                    Text("\(report.length)").font(.custom("EpilogueRoman-Bold", fixedSize: 21)).tracking(-0.6).foregroundStyle(Theme.ink)
                }
                .frame(width: 116, height: 116).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title(21, .headline)).tracking(-0.4).foregroundStyle(Theme.ink)
                    Text(Words.range(report.start...report.end)).font(.text(15, .semibold, .subheadline)).foregroundStyle(Theme.soft)
                    Text(Words.days(report.length)).font(.text(18, .bold)).foregroundStyle(Theme.accent).padding(.top, 2)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach([report.lengthLine] + report.lines, id: \.self) { Text($0).font(.text(16)).foregroundStyle(Theme.ink) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading).padding(18).background(Theme.card, in: .rect(cornerRadius: 26))
        .accessibilityElement(children: .combine)
    }

    private var flower: Flower {
        let bleeding = report.periodDays ?? 0
        return Flower(petals: (1...report.length).map { $0 <= bleeding ? .period : $0 <= report.length / 2 ? .before : .after }, middle: 0.4)
    }
}

struct ReportsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Page(fill: Theme.screen, chip: Theme.card, title: "Cycle reports", close: { dismiss() }) {
            LazyVStack(spacing: 14) {
                Text("Each cycle next to the ones before it. Only your own dates are compared, on this iPhone.")
                    .font(.text(16)).foregroundStyle(Theme.soft).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(model.reports) { report in
                    ReportCard(report: report, title: Month(report.start).year == Month(model.today).year ? Words.month(Month(report.start)) : "\(Words.shortMonth(Month(report.start))) \(String(Month(report.start).year))")
                }
            }
            .padding(.top, 14).padding(.horizontal, -8)
        } bottom: { EmptyView() }
    }
}

/// What came this month, what is here, and what comes next. Everything listed is already in the app.
struct ColorsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var pays = false

    var body: some View {
        let here = PetalColor.allCases.filter { $0.isHere(on: model.today) }, new = here.filter { $0.isNew(on: model.today) }
        Page(fill: Theme.screen, chip: Theme.card, title: "New each month", close: { dismiss() }) {
            VStack(alignment: .leading, spacing: 12) {
                Text("One more flower color on the 1st of each month, and a report after each cycle.")
                    .font(.text(16)).foregroundStyle(Theme.soft).fixedSize(horizontal: false, vertical: true)
                if !new.isEmpty { list("New this month", new) }
                list("Here now", here.filter { !new.contains($0) })
                list("Coming", PetalColor.coming(after: model.today))
                Text(model.paid ? "Your color shows on Today and in your widgets. Calendar colors stay the same." : "New colors are part of Cyclamen Plus.")
                    .font(.text(15)).foregroundStyle(Theme.soft).padding(.top, 6)
            }
            .padding(.top, 14).padding(.horizontal, -8)
        } bottom: { EmptyView() }
        .fullScreenCover(isPresented: $pays) { PayView { pays = false } }
    }

    @ViewBuilder private func list(_ title: String, _ colors: [PetalColor]) -> some View {
        if !colors.isEmpty {
            Text(title).font(.title(21, .headline)).tracking(-0.4).foregroundStyle(Theme.ink).padding(.top, 10).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(colors) { color in
                    if color != colors.first { Rectangle().fill(Theme.line).frame(height: 1.5) }
                    row(color)
                }
            }
            .padding(.horizontal, 16).background(Theme.card, in: .rect(cornerRadius: 24))
        }
    }

    @ViewBuilder private func row(_ color: PetalColor) -> some View {
        let isHere = color.isHere(on: model.today), isOn = model.petals == color
        let content = HStack(spacing: 14) {
            Flower.whole(color).frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(color.name).font(.text(18, .bold)).foregroundStyle(Theme.ink)
                if let month = color.month { Text(isHere ? "\(Words.month(month)) \(String(month.year))" : "\(Words.month(month)) 1").font(.text(15, .medium, .subheadline)).foregroundStyle(Theme.soft) }
            }
            Spacer(minLength: 0)
            if isOn { Image(systemName: "checkmark.circle.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(Theme.accent) }
        }
        .padding(.vertical, 7).contentShape(.rect)
        if isHere {
            Button { if model.paid || color == .cyclamen { model.change { $0.settings.petals = color } } else { pays = true } } label: { content }
                .buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
        } else {
            content.accessibilityElement(children: .combine)
        }
    }
}
