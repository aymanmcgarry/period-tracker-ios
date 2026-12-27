import SwiftUI

/// Step 29: "How was today?". Optional and free. Flow is only asked on days of a period.
struct NoteSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    let day: Day
    /// What was changed here and not saved yet.
    @State private var edited: DayNote?

    /// Starts from what is saved for that day, wherever this was opened.
    private var note: DayNote { edited ?? model.journal.note(on: day) ?? DayNote(day: day) }

    private func change(_ edit: (inout DayNote) -> Void) {
        var new = note
        edit(&new)
        edited = new
    }

    var body: some View {
        SheetPage(title: day == model.today ? "How was today?" : Words.atStart(Words.medium(day)), detail: "Tap what fits, or nothing.") {
            if note.flow != nil || model.journal.period(on: day, today: model.today) != nil {
                heading("Flow")
                grid(3) {
                    ForEach(DayNote.Flow.allCases, id: \.self) { flow in
                        choice(flow.name, on: note.flow == flow) { change { $0.flow = $0.flow == flow ? nil : flow } }
                    }
                }
                .padding(.bottom, 8)
            }
            heading("Symptoms")
            grid(2) {
                ForEach(DayNote.Symptom.allCases, id: \.self) { symptom in
                    choice(symptom.name, on: note.symptoms.contains(symptom)) { change { $0.symptoms.formSymmetricDifference([symptom]) } }
                }
            }
            Text("Kept on this iPhone, never in Apple Health or a widget.").font(.text(14.5, .medium, .footnote)).foregroundStyle(Theme.soft).padding(.vertical, 6)
        } bottom: {
            Button("Save") {
                model.change { $0.journal.save(note) }
                if model.alert == nil { dismiss() }
            }
            .buttonStyle(BigButton())
            Button("Cancel") { dismiss() }.buttonStyle(QuietButton())
        }
    }

    private func heading(_ text: String) -> some View {
        Text(say(text)).font(.text(17, .bold)).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
    }

    private func grid(_ columns: Int, @ViewBuilder _ content: () -> some View) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: size.isAccessibilitySize ? 1 : columns), spacing: 10, content: content)
    }

    private func choice(_ name: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(name).font(.text(17, .bold)).multilineTextAlignment(.center)
                // One long word shrinks. Left to wrap, German "Rückenschmerzen" broke before its last letter.
                .lineLimit(name.contains(" ") ? 2 : 1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 8)
                .background(on ? Theme.red : Theme.pink, in: .rect(cornerRadius: 18)).foregroundStyle(on ? .white : Theme.ink)
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}
