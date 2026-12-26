import SwiftUI
import UniformTypeIdentifiers

/// The saved copy as a file the person keeps wherever they like.
struct CopyFile: FileDocument {
    static let readableContentTypes = [UTType.json]
    let data: Data
    init(_ journal: Journal) { data = (try? SavedCopy.write(journal)) ?? Data() }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
    static func name(_ day: Day) -> String { say("Cyclamen copy {0}", day) }
}

/// Steps 6 and 7: offered only after the first answer.
struct ReminderOffer: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var refused = false

    var body: some View {
        Page(close: skip) {
            Headline("Want a heads-up?", say("A quiet note {0} before your next period. It never says the word period.", Words.days(model.settings.reminderDaysBefore)))
            HStack(spacing: 12) {
                Image("Logo").resizable().frame(width: 42, height: 42).clipShape(.rect(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cyclamen").font(.system(size: 15, weight: .semibold))
                    Text(Reminder.text(daysBefore: model.settings.reminderDaysBefore)).font(.system(size: 15))
                }
                Spacer()
            }
            .foregroundStyle(.black).padding(13).background(.white.opacity(0.94), in: .rect(cornerRadius: 22))
            .padding(.horizontal, 14).padding(.vertical, 44)
            .background(LinearGradient(colors: [Color(hex: 0x8E1BD1), Theme.magenta, Color(hex: 0xFF9A00)], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 26))
            .padding(.vertical, 28)
            .accessibilityElement(children: .combine)
            ReminderTimes()
        } bottom: {
            Button("Continue") {
                Task {
                    if await model.turnOnReminder() { skip() } else { refused = true }
                }
            }
            .buttonStyle(BigButton())
            Button("Not now", action: skip).buttonStyle(QuietButton())
        }
        .alert("Notifications are off for this app. You can turn them on in iPhone Settings.", isPresented: $refused) { Button("OK", action: skip) }
    }

    private func skip() {
        model.change { $0.settings.reminderOffered = true }
        dismiss()
    }
}

struct ReminderTimes: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var size

    /// Side by side there is no room for very large letters: the days wrapped into the row below.
    @ViewBuilder private func row(_ name: String, @ViewBuilder _ control: () -> some View) -> some View {
        if size.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                Text(say(name)).font(.text(17, .semibold))
                control().fixedSize()
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 10)
        } else {
            HStack { Text(say(name)).font(.text(17, .semibold)); Spacer(); control() }.frame(minHeight: 52)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            row("Tell me") {
                Picker("Tell me", selection: Binding { model.settings.reminderDaysBefore } set: { days in model.change { $0.settings.reminderDaysBefore = days } }) {
                    ForEach(1..<8) { Text(say("{0} before", Words.days($0))).tag($0) }
                }
                .labelsHidden()
            }
            Rectangle().fill(Theme.line).frame(height: 1.5)
            row("At") {
                DatePicker("At", selection: Binding {
                    model.today.date(hour: model.settings.reminderHour, minute: model.settings.reminderMinute)
                } set: { time in
                    let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
                    model.change { $0.settings.reminderHour = parts.hour ?? 9; $0.settings.reminderMinute = parts.minute ?? 0 }
                }, displayedComponents: .hourAndMinute).labelsHidden()
            }
        }
        .foregroundStyle(Theme.ink).tint(Theme.accent)
    }
}

/// Steps 22 and 23. Every setting is free.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Lock.self) private var lock
    @Environment(Unlock.self) private var unlock
    @Environment(\.dismiss) private var dismiss
    @State private var copy: CopyFile?
    @State private var asksDelete = false
    @State private var cover: Cover?
    @State private var notice: String?
    @State private var managesPlan = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    // Either permission can be taken away later, in iPhone Settings or in Health. The switches then show what is true.
    @State private var notificationsOff = false
    @State private var healthRefused = false

    enum Cover: Identifiable { case how, privacy, older, pay, year, colors, doctor; var id: Self { self } }

    var body: some View {
        Page(fill: Theme.screen, chip: Theme.card, title: "Settings", close: { dismiss() }) {
            VStack(spacing: 12) {
                card {
                    toggle(say("Lock with {0}", say(Lock.name)), on: model.settings.locked) { on in Task { await setLock(on) } }
                    if model.mayShowFertileWindow {
                        line
                        toggle("Show fertile window", on: model.journal.showsFertileWindow) { on in model.change { $0.journal.showsFertileWindow = on } }
                    }
                    if !model.estimate.usesOwnDates {
                        line
                        let length = model.journal.usualLength ?? Estimate.defaultLength
                        Stepper(value: Binding { length } set: { new in model.change { $0.journal.usualLength = new } }, in: 20...60) { label("Usual cycle length", Words.days(length)) }
                            .frame(minHeight: 58)
                    }
                    line
                    toggle("Reminder", notificationsOff ? "Notifications are off in iPhone Settings" : "Before your next period", on: model.settings.reminderOn && !notificationsOff) { on in Task { await setReminder(on) } }
                    if model.settings.reminderOn, !notificationsOff { ReminderTimes() }
                }
                card {
                    if model.health.isAvailable {
                        toggle("Apple Health", healthRefused ? "Not allowed in Health, so nothing is saved there" : "Read and save period dates", on: model.settings.healthOn && !healthRefused) { on in Task { await setHealth(on) } }
                        line
                    }
                    link("Add older periods", "From Health, by hand or a saved copy") { cover = .older }
                    line
                    link("Save a copy", "A file you keep, to move phones") { copy = CopyFile(model.journal) }
                    line
                    if !model.journal.periods.isEmpty {
                        link("Page for my doctor", "Your dates on one page, to share or print") { cover = .doctor }
                        line
                    }
                    link("Delete everything", "Erases every date and note in this app") { asksDelete = true }
                }
                card {
                    link("How estimates work") { cover = .how }
                    line
                    link("Privacy") { cover = .privacy }
                    line
                    link("Send feedback", "By email. Please leave out health details.") {
                        openURL(Links.contact) { opened in if !opened { notice = say("Write to {0}", Links.contactAddress) } }
                    }
                    line
                    link("New each month", "Flower colors and cycle reports") { cover = .colors }
                    line
                    if let plan = model.saved.plan, model.paid {
                        label("Cyclamen Plus", planDetail(plan)).frame(minHeight: 58)
                        line
                        link("Manage subscription", "Change or cancel it with Apple") { managesPlan = true }
                        line
                        label("Add a widget", "Hold your Home Screen, tap Edit, then Add Widget, and search Cyclamen.").frame(minHeight: 58)
                    } else {
                        link("Cyclamen Plus", "12 months, widgets, patterns, reports") { cover = .pay }
                        line
                        link("Restore purchase") { Task { await unlock.restore() } }
                    }
                }
                Text("Your dates live on this iPhone. We never see them.").font(.text(15, .semibold)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center).padding(.top, 10)
            }
            .padding(.top, 16).padding(.horizontal, -8)
        } bottom: { EmptyView() }
        .tint(Theme.accent)
        .task(id: phase) {
            healthRefused = model.settings.healthOn && !model.health.mayWrite
            notificationsOff = await Reminder.isRefused()
        }
        // Apple's own sheet. Afterwards the plan may have changed.
        .manageSubscriptionsSheet(isPresented: $managesPlan)
        .onChange(of: managesPlan) { _, isOpen in if !isOpen { Task { await unlock.check() } } }
        .fullScreenCover(item: $cover) { cover in
            switch cover {
            case .how: HowView()
            case .privacy: PrivacyView()
            case .older: OlderView()
            case .pay: PayView { self.cover = .year }
            case .year: YearView()
            case .colors: ColorsView()
            case .doctor: DoctorView()
            }
        }
        .fileExporter(isPresented: Binding { copy != nil } set: { if !$0 { copy = nil } }, document: copy, contentType: .json, defaultFilename: CopyFile.name(model.today)) { result in
            if case .success = result { model.change { $0.settings.copyOffered = true } }
        }
        .alert("Delete every date and note in this app?", isPresented: $asksDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete everything", role: .destructive) { model.deleteEverything(); dismiss() }
        } message: {
            Text(model.settings.healthOn ? "This can’t be undone. Dates already saved in Apple Health stay there until you delete them in Health." : "This can’t be undone.")
        }
        .alert(unlock.notice ?? "", isPresented: Binding { unlock.notice != nil && cover == nil } set: { if !$0 { unlock.notice = nil } }) {}
        .alert(say(notice ?? ""), isPresented: Binding { notice != nil } set: { if !$0 { notice = nil } }) {}
    }

    private func planDetail(_ plan: Plan) -> String {
        if plan.paymentProblem { return say("Apple couldn’t charge your card. Update it in Manage subscription to keep Plus.") }
        let day = Words.long(Day(plan.until))
        return plan.renews ? say("Renews {0}", day) : say("Cancelled. Stays on until {0}.", day)
    }

    private var line: some View { Rectangle().fill(Theme.line).frame(height: 1.5) }

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: 0, content: content).padding(.horizontal, 18).padding(.vertical, 3).background(Theme.card, in: .rect(cornerRadius: 24))
    }

    private func label(_ title: String, _ detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(say(title)).font(.text(17, .semibold)).foregroundStyle(Theme.ink)
            if let detail { Text(say(detail)).font(.text(14.5, .medium, .subheadline)).foregroundStyle(Theme.soft) }
        }
        .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 9)
    }

    private func toggle(_ title: String, _ detail: String? = nil, on: Bool, set: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding { on } set: { set($0) }) { label(title, detail) }.tint(Theme.magenta).frame(minHeight: 52)
    }

    private func link(_ title: String, _ detail: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack { label(title, detail); Image(systemName: "chevron.forward").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.soft) }
                .frame(minHeight: 52).contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func setLock(_ on: Bool) async {
        // Asks both ways, so nobody else can turn it off.
        if await lock.check() { model.change { $0.settings.locked = on } } else if on { notice = say("The lock was not turned on. It needs {0} or an iPhone passcode.", say(Lock.name)) }
    }

    private func setReminder(_ on: Bool) async {
        if !on { model.change { $0.settings.reminderOn = false } } else if await !model.turnOnReminder() {
            notice = "Notifications are off for this app. You can turn them on in iPhone Settings."
        }
    }

    private func setHealth(_ on: Bool) async {
        guard on else { model.change { $0.settings.healthOn = false }; return }
        do {
            try await model.health.askToReadAndWrite()
            let count = model.merge(try await model.health.periods(today: model.today))
            guard model.health.mayWrite else {
                notice = "This app may not save to Apple Health. You can change that in Health, under your picture, Apps."
                return
            }
            model.change { $0.settings.healthOn = true }
            healthRefused = false
            if count > 0 { notice = AppModel.added(count) }
        } catch {
            notice = "Apple Health could not be reached. Please try again."
        }
    }
}

struct HowView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Page(symbol: "chevron.backward", label: "Back", leading: true, close: { dismiss() }) {
            Headline("How estimates work")
            VStack(alignment: .leading, spacing: 18) {
                part("Next period", "Your last start date plus your average cycle, from up to six recent cycles.")
                if model.mayShowFertileWindow { part("Fertile window", "Six days, ending about 13 days before your next expected period. If your cycles vary, it gets wider.") }
                part("Plan around it", "The app leaves room before and after each expected period. The room grows the further ahead you look and the more your cycles vary.")
                part("What it can’t know", "It can’t see ovulation. Illness, stress, birth control and pregnancy all change the dates.")
                part("See a doctor if", "A period lasts over 8 days, cycles run under 24 or over 38 days, or your periods stop.")
                Note(text: "Not birth control, and not medical advice.")
                // The alignment goes on the text itself, because a link centers its own lines.
                Link(destination: Links.doctor) { Text("When to see a doctor, from the US Office on Women’s Health").multilineTextAlignment(.leading) }
                    .font(.text(16, .bold)).tint(Theme.accent).frame(minHeight: 44)
                Link("The method, from Apple", destination: Links.method).font(.text(16, .bold)).tint(Theme.accent).frame(minHeight: 44)
            }
            .padding(.top, 20)
        } bottom: { EmptyView() }
    }

    private func part(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(say(title)).font(.title(19, .headline)).tight(-0.3).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
            Text(say(text)).font(.text(16)).foregroundStyle(Theme.soft)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct PrivacyView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Page(symbol: "chevron.backward", label: "Back", leading: true, close: { dismiss() }) {
            Headline("Privacy")
            VStack(alignment: .leading, spacing: 16) {
                text("We collect nothing. There is no account, no server, no ads and no tracking. What you log never leaves this iPhone unless you send it somewhere.")
                text("iPhone encrypts the file with your dates and notes. It is left out of iCloud and computer backups, so if you lose this iPhone, only a saved copy can bring everything back.")
                text("Apple Health is off until you turn it on. The app then reads and saves period dates only, never estimates, flow or symptoms.")
                text("A saved copy and a doctor page are ordinary files. Anyone you give them to can read them.")
                text("Anyone who can unlock this iPhone could open the app. The lock in Settings adds one more step.")
                text("Apple handles payments. We never see who paid. This iPhone remembers when your plan renews and the flower color you picked.")
                Link("This page on the web", destination: Links.privacyPage).font(.text(16, .bold)).tint(Theme.accent).frame(minHeight: 44)
            }
            .padding(.top, 20)
        } bottom: { EmptyView() }
    }
    private func text(_ value: String) -> some View { Text(say(value)).font(.text(17)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true) }
}
