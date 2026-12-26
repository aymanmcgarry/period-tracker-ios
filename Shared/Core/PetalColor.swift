import Foundation

/// The colors a flower can have, oldest first. The first is everyone's, the rest come with a plan.
/// Each monthly update adds one: `python3 scripts/add_color.py` moves the next one here from `later/petal-colors.json`.
enum PetalColor: String, Codable, CaseIterable, Identifiable {
    case cyclamen, iris

    var id: Self { self }
    var name: String { say(rawValue.prefix(1).uppercased() + rawValue.dropFirst()) }
    static var newest: PetalColor { allCases.last! }

    /// Inside and tip of the petals for period days, days before, fertile days and days after.
    var hexes: [UInt] {
        switch self {
        case .cyclamen: [0xC4001A, 0xFF3B3B, 0xFF8FC0, 0xFFD0E4, 0xFF9A00, 0xFFE14A, 0x8E1BD1, 0xD98BFF]
        case .iris: [0x2A1AA0, 0x5A4BFF, 0x9C8CFF, 0xD2C8FF, 0xFFB000, 0xFFE66B, 0x0068B8, 0x4CC3FF]
        }
    }

    /// What the flower really shows: the chosen color while the plan is on, and the free one otherwise.
    static func shown(chosen: PetalColor?, paid: Bool) -> PetalColor { paid ? chosen ?? .cyclamen : .cyclamen }
}
