import SwiftUI

/// Step 20: one page, with no name on it, made on the phone.
struct DoctorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var file: URL?
    @State private var addsNotes = true

    private var sheet: DoctorPage { DoctorPage(estimate: model.estimate, addsNotes: addsNotes) }

    var body: some View {
        Page(fill: Theme.screen, chip: Theme.card, title: "For your doctor", close: { dismiss() }) {
            let page = sheet
            GeometryReader { space in
                page.scaleEffect(space.size.width / DoctorPage.size.width, anchor: .topLeading)
            }
            .environment(\.layoutDirection, .leftToRight)
            .aspectRatio(DoctorPage.size.width / DoctorPage.size.height, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 6)).shadow(color: Theme.wine.opacity(0.3), radius: 14, y: 10)
            .padding(.top, 22)
            .accessibilityElement(children: .contain)
            if model.journal.notes != nil {
                Toggle("Add flow and symptoms", isOn: $addsNotes).font(.text(17, .semibold)).foregroundStyle(Theme.ink).tint(Theme.magenta)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .padding(.horizontal, 18).frame(minHeight: 58).background(Theme.card, in: .rect(cornerRadius: 20)).padding(.top, 22)
            }
        } bottom: {
            if let file {
                ShareLink(item: file) { Text("Share or print") }.buttonStyle(BigButton())
            } else {
                Text("The page could not be made.").font(.text(16, .bold)).foregroundStyle(Theme.ink)
            }
            Text("The page is made on your iPhone. You choose where it goes.").font(.text(15)).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
        }
        .onAppear { file = sheet.pdf() }
        .onChange(of: addsNotes) { file = sheet.pdf() }
        .onDisappear { if let file { try? FileManager.default.removeItem(at: file) } }
    }
}

struct DoctorPage: View {
    static let size = CGSize(width: 612, height: 792) // US Letter
    let estimate: Estimate
    var addsNotes = true

    var body: some View {
        let words = DoctorWords(estimate, addsNotes: addsNotes)
        VStack(alignment: .leading, spacing: 0) {
            Text("Menstrual history").font(.fixedTitle(28))
            if let span = words.span { Text(span).font(face(14)).foregroundStyle(grey).padding(.top, 6) }
            row(["Start", "End", "Days", "Cycle"].map { say($0) }, bold: true).padding(.top, 22)
            ForEach(words.rows, id: \.self) { row($0) }
            if let summary = words.summary { Text(summary).font(face(14, bold: true)).padding(.top, 20) }
            if let noted = words.noted { Text(noted).font(face(13)).fixedSize(horizontal: false, vertical: true).padding(.top, 10) }
            if words.hasGap { Text("* A period may not have been logged in this gap, so it is left out of the average.").font(face(12)).foregroundStyle(grey).padding(.top, 8) }
            Text("Cycle is the number of days from one start to the next. Everything was entered by the user. No name on this page.")
                .font(face(12)).foregroundStyle(grey).padding(.top, 8)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color(hex: 0x1C1C1F)).padding(48)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading).background(.white)
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
    }

    private let grey = Color(hex: 0x55525A)
    private func face(_ size: CGFloat, bold: Bool = false) -> Font { .fixedText(size, bold ? .bold : .medium) }

    private func row(_ cells: [String], bold: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(cells.enumerated()), id: \.offset) { index, text in
                    Text(text).font(face(14.5, bold: bold)).frame(maxWidth: index < 2 ? .infinity : 90, alignment: .leading)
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
