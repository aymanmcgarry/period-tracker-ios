import Foundation

/// What is known about the monthly plan. Kept with the dates, so a phone without a connection still knows it is paid.
struct Plan: Codable, Equatable {
    /// The day Apple renews it, or the day it stops.
    var until: Date
    var renews = true
    /// Apple could not charge the card, and still keeps the plan open for a while.
    var paymentProblem = false

    /// A renewal the phone hasn't heard about yet must never lock out someone who paid.
    static let leeway: TimeInterval = 3 * 86_400

    func isOn(at now: Date) -> Bool { now < until + (renews ? Self.leeway : 0) }

    enum Status { case active, grace, retrying, expired, refused, unknown }

    /// Turns Apple's answer into a plan, or nothing when it has ended.
    static func read(expires: Date, refunded: Bool, status: Status, graceEnds: Date?, renews: Bool, now: Date) -> Plan? {
        if refunded { return nil }
        switch status {
        case .active: return Plan(until: max(expires, now), renews: renews)
        case .grace: return Plan(until: max(graceEnds ?? expires, now), renews: renews, paymentProblem: true)
        case .retrying, .expired, .refused: return nil
        case .unknown:
            let plan = Plan(until: expires, renews: renews)
            return plan.isOn(at: now) ? plan : nil
        }
    }
}
