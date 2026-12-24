import SwiftUI

/// Step 20: one page, with no name on it, made on the phone.
struct DoctorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var file: URL?

    var body: some View {
        Page(fill: Theme.screen, chip: Theme.card, title: "For your doctor", close: { dismiss() }) {
            let page = DoctorPage(estimate: model.estimate)
            GeometryReader { space in
                page.scaleEffect(space.size.width / DoctorPage.size.width, anchor: .topLeading)
            }
            .aspectRatio(DoctorPage.size.width / DoctorPage.size.height, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 6)).shadow(color: Theme.wine.opacity(0.3), radius: 14, y: 10)
            .padding(.top, 22)
            .accessibilityElement(children: .contain)
        } bottom: {
            if let file {
                ShareLink(item: file) { Text("Share or print") }.buttonStyle(BigButton())
            } else {
                Text("The page could not be made.").font(.text(16, .bold)).foregroundStyle(Theme.ink)
            }
            Text("The page is made on your iPhone. You choose where it goes.").font(.text(15)).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
        }
        .onAppear { file = DoctorPage(estimate: model.estimate).pdf() }
        .onDisappear { if let file { try? FileManager.default.removeItem(at: file) } }
    }
}

struct DoctorPage: View {
    static let size = CGSize(width: 612, height: 792) // US Letter
    let estimate: Estimate

    var body: some View {
        let periods = Array(estimate.journal.periods.suffix(20))
        VStack(alignment: .leading, spacing: 0) {
            Text("Menstrual history").font(.custom("EpilogueRoman-Bold", fixedSize: 28))
            if let first = periods.first { Text(say("{0} to {1}", Words.dated(first.start), Words.dated(estimate.today))).font(face(14)).foregroundStyle(grey).padding(.top, 6) }
            row(["Start", "End", "Days", "Cycle"], bold: true).padding(.top, 22)
            ForEach(periods.reversed()) { period in
                let cycle = estimate.cycles.first { $0.start == period.start }
                row([Words.dated(period.start), period.end.map(Words.dated) ?? "Not over", period.length.map(String.init) ?? "",
                     cycle.map { "\($0.length)\(estimate.suspectedGaps.contains($0) ? " *" : "")" } ?? "Now"])
            }
            if let shortest = estimate.shortest, let longest = estimate.longest {
                Text(say("Recent cycles: {0} days, average {1}. Period: about {2}.", shortest == longest ? "\(shortest)" : say("{0} to {1}", shortest, longest), estimate.cycleLength, Words.days(estimate.periodDays)))
                    .font(face(14, bold: true)).padding(.top, 20)
            }
            if !estimate.suspectedGaps.isEmpty { Text("* A period may not have been logged in this gap, so it is left out of the average.").font(face(12)).foregroundStyle(grey).padding(.top, 8) }
            Text("Cycle is the number of days from one start to the next. Dates were entered by the user. No name on this page.")
                .font(face(12)).foregroundStyle(grey).padding(.top, 8)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color(hex: 0x1C1C1F)).padding(48)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading).background(.white)
    }

    private let grey = Color(hex: 0x55525A)
    private func face(_ size: CGFloat, bold: Bool = false) -> Font { .custom(bold ? "HankenGrotesk-Bold" : "HankenGrotesk-Medium", fixedSize: size) }

    private func row(_ cells: [String], bold: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(cells.enumerated()), id: \.offset) { index, text in
                    Text(say(text)).font(face(14.5, bold: bold)).frame(maxWidth: index < 2 ? .infinity : 90, alignment: .leading)
                }
            }
            .frame(height: 25)
            Rectangle().fill(Color(hex: 0xDDDDDD)).frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }

    @MainActor func pdf() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(say("Cycle history") + ".pdf")
        var box = CGRect(origin: .zero, size: Self.size), done = false
        ImageRenderer(content: self).render { _, draw in
            guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            draw(context)
            context.endPDFPage()
            context.closePDF()
            done = true
        }
        return done ? url : nil
    }
}
