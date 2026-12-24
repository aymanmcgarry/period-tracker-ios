import Foundation

/// The colors a flower can have. The first is everyone's. Subscribers get one more each month, and each is already in the app with its month.
/// `scripts/before_submitting.py` fails when fewer than six months are left, so add the next ones before that.
enum PetalColor: String, Codable, CaseIterable, Identifiable {
    case cyclamen, iris, camellia, daffodil, tulip, poppy, hydrangea

    var id: Self { self }
    var name: String { say(rawValue.prefix(1).uppercased() + rawValue.dropFirst()) }

    /// The month it arrives. Empty for the one everybody has.
    var month: Month? {
        switch self {
        case .cyclamen: nil
        case .iris: Month(2027, 1)
        case .camellia: Month(2027, 2)
        case .daffodil: Month(2027, 3)
        case .tulip: Month(2027, 4)
        case .poppy: Month(2027, 5)
        case .hydrangea: Month(2027, 6)
        }
    }

    func isHere(on today: Day) -> Bool { month.map { $0 <= Month(today) } ?? true }
    func isNew(on today: Day) -> Bool { month == Month(today) }

    static func coming(after today: Day) -> [PetalColor] { allCases.filter { !$0.isHere(on: today) } }

    /// What the flower really shows: the chosen color while the plan is on, and the free one otherwise.
    static func shown(chosen: PetalColor?, paid: Bool, today: Day) -> PetalColor {
        guard paid, let chosen, chosen.isHere(on: today) else { return .cyclamen }
        return chosen
    }
}
