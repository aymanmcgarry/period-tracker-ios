/// The optional "How was today?" for one day. The app shows it back and counts it, and never says what it means.
struct DayNote: Codable, Equatable {
    enum Flow: String, Codable, CaseIterable { case light, medium, heavy }
    enum Symptom: String, Codable, CaseIterable { case cramps, headache, backache, bloating, tired, lowMood }

    let day: Day
    var flow: Flow?
    var symptoms: Set<Symptom> = []

    var isEmpty: Bool { flow == nil && symptoms.isEmpty }

    init(day: Day, flow: Flow? = nil, symptoms: Set<Symptom> = []) { self.day = day; self.flow = flow; self.symptoms = symptoms }

    private enum CodingKeys: String, CodingKey { case day, flow, symptoms }

    /// Skips a choice this version doesn't know, so a copy from a newer version still opens.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        day = try values.decode(Day.self, forKey: .day)
        flow = try values.decodeIfPresent(String.self, forKey: .flow).flatMap(Flow.init(rawValue:))
        symptoms = Set(try values.decodeIfPresent([String].self, forKey: .symptoms)?.compactMap(Symptom.init(rawValue:)) ?? [])
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(day, forKey: .day)
        try values.encodeIfPresent(flow, forKey: .flow)
        try values.encode(Symptom.allCases.filter(symptoms.contains), forKey: .symptoms)
    }
}

extension Journal {
    func note(on day: Day) -> DayNote? { notes?.first { $0.day == day } }

    /// Saving an empty note removes it.
    mutating func save(_ note: DayNote) {
        var all = (notes ?? []).filter { $0.day != note.day }
        if !note.isEmpty { all.append(note) }
        notes = all.isEmpty ? nil : all.sorted { $0.day < $1.day }
    }

    /// Adds notes for days that have none here, and says how many went in.
    mutating func merge(_ others: [DayNote], today: Day) -> Int {
        let new = others.filter { !$0.isEmpty && $0.day <= today && note(on: $0.day) == nil }
        for note in new { save(note) }
        return new.count
    }

    /// How many days each choice was noted on, in the order the page offers them. Choices never noted are left out.
    func counts(from first: Day) -> (flow: [(DayNote.Flow, Int)], symptoms: [(DayNote.Symptom, Int)]) {
        let shown = (notes ?? []).filter { $0.day >= first }
        return (DayNote.Flow.allCases.map { flow in (flow, shown.filter { $0.flow == flow }.count) }.filter { $0.1 > 0 },
                DayNote.Symptom.allCases.map { symptom in (symptom, shown.filter { $0.symptoms.contains(symptom) }.count) }.filter { $0.1 > 0 })
    }
}
