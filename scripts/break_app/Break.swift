import SwiftUI

/// Only in the copy that `scripts/break_app.py` makes. Each `brk(12, value)` hands its value on, unless 12 is the one being broken.
enum Breaks {
    nonisolated(unsafe) static var active = Int(ProcessInfo.processInfo.environment["BREAK"] ?? "") ?? -1
    nonisolated(unsafe) private static var seen: Set<Int> = []
    private static let gate = NSLock()

    static func note(_ number: Int) { gate.withLock { _ = seen.insert(number) } }
    static func takeSeen() -> Set<Int> { gate.withLock { defer { seen = [] }; return seen } }
}

protocol Breakable { var broken: Self { get } }

func brk<T: Breakable>(_ number: Int, _ value: T) -> T {
    Breaks.note(number)
    return Breaks.active == number ? value.broken : value
}

// The same for what is known to be one kind of thing. Swift gives up on a long page full of the one above.
func brkBool(_ number: Int, _ value: Bool) -> Bool { brk(number, value) }
func brkColor(_ number: Int, _ value: Color) -> Color { brk(number, value) }
func brkString(_ number: Int, _ value: String) -> String { brk(number, value) }

extension View {
    @ViewBuilder func brkLimit(_ number: Int) -> some View {
        let _ = Breaks.note(number)
        if Breaks.active == number { lineLimit(1) } else { self }
    }
}

extension Bool: Breakable { var broken: Bool { !self } }
extension Int: Breakable { var broken: Int { self + 1 } }
extension Double: Breakable { var broken: Double { self * 1.2 + 1 } }
extension CGFloat: Breakable { var broken: CGFloat { self * 1.2 + 1 } }
extension String: Breakable { var broken: String { self + "x" } }
extension Color: Breakable { var broken: Color { .green } }
extension Day: Breakable { var broken: Day { self + 1 } }
extension Month: Breakable { var broken: Month { advanced(by: 1) } }
extension PetalColor: Breakable { var broken: PetalColor { self == .iris ? .cyclamen : .iris } }
extension Period: Breakable { var broken: Period { Period(start: start - 1, end: end) } }
/// Without the newest period.
extension Journal: Breakable { var broken: Journal { var other = self; if let last { other.delete(last) }; return other } }
extension PickedDays: Breakable { var broken: PickedDays { PickedDays() } }
extension Estimate: Breakable { var broken: Estimate { Estimate(journal, today: today + 1) } }
extension WidgetState: Breakable { var broken: WidgetState { WidgetState(estimate: estimate?.broken, paid: !paid, petals: petals.broken, oneColor: oneColor) } }
extension ClosedRange: Breakable where Bound == Day { var broken: ClosedRange<Day> { (lowerBound + 1)...(upperBound + 1) } }
extension Array: Breakable { var broken: [Element] { Array(dropLast()) } }
extension Optional: Breakable where Wrapped: Breakable { var broken: Wrapped? { nil } }
