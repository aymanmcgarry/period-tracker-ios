import HealthKit

/// Reads and writes period dates in Apple Health, only after the person turns it on. Estimates are never written.
@MainActor
final class Health {
    // Apple's own numbers for the amount of bleeding: 1 is "not specified", 5 is "none".
    private static let unspecified = 1, noBleeding = 5
    private let store = HKHealthStore()
    private let type = HKCategoryType(.menstrualFlow)
    private var writing: Task<Void, Never>?

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func askToRead() async throws { try await store.requestAuthorization(toShare: [], read: [type]) }
    func askToReadAndWrite() async throws { try await store.requestAuthorization(toShare: [type], read: [type]) }
    var mayWrite: Bool { store.authorizationStatus(for: type) == .sharingAuthorized }

    /// Apple never tells an app that reading was refused. It just finds nothing.
    func periods(today: Day) async throws -> [Period] {
        Journal.periods(fromDays: try await daysFromOtherApps(), today: today)
    }

    private func daysFromOtherApps() async throws -> [Day] {
        let samples = try await HKSampleQueryDescriptor(predicates: [.categorySample(type: type)], sortDescriptors: []).result(for: store)
        return samples
            .filter { $0.value != Self.noBleeding && $0.sourceRevision.source != HKSource.default() }
            .flatMap { sample -> [Day] in
                let zone = (sample.metadata?[HKMetadataKeyTimeZone] as? String).flatMap(TimeZone.init(identifier:)) ?? .current
                let first = Day(sample.startDate, in: zone)
                // A sample that ends at midnight belongs to the day before.
                let last = max(first, Day(sample.endDate.addingTimeInterval(-1), in: zone))
                return Array(first...min(last, first + Journal.longestPeriod))
            }
    }

    /// Replaces this app's own entries, so fixed or deleted dates change in Health too. Other apps' entries are never touched.
    func write(_ periods: [Period]) {
        let before = writing
        writing = Task {
            await before?.value
            guard mayWrite else { return }
            let already = Set((try? await daysFromOtherApps()) ?? [])
            let samples = periods.flatMap { period in
                (period.start...(period.end ?? period.start)).filter { !already.contains($0) }.map { day in
                    let time = min(day.date(), .now)
                    return HKCategorySample(type: type, value: Self.unspecified, start: time, end: time, metadata: [
                        HKMetadataKeyMenstrualCycleStart: day == period.start, HKMetadataKeyTimeZone: TimeZone.current.identifier,
                    ])
                }
            }
            let own = HKQuery.predicateForObjects(from: HKSource.default())
            _ = try? await store.deleteObjects(of: type, predicate: own)
            if !samples.isEmpty { try? await store.save(samples) }
        }
    }
}
