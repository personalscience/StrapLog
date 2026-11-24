import Foundation
import HealthKit
import StrapLogCore

/// Writes finished recordings to Apple Health. Write-only: StrapLog never reads from it. Every
/// object carries the recording's `HealthExport.key` as its external UUID, which is how a
/// recording's samples are found again to replace or remove them.
struct HealthKitSink: HealthSink {
    private let store = HKHealthStore()

    private static let heartRate = HKQuantityType(.heartRate)
    private static let sdnn = HKQuantityType(.heartRateVariabilitySDNN)
    private static var types: [HKSampleType] { [heartRate, sdnn, HKSeriesType.heartbeat()] }

    /// Throws if Health is missing on this device or the user declined any of the three types:
    /// the request itself succeeds either way.
    func authorize() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HKError(.errorHealthDataUnavailable) }
        try await store.requestAuthorization(toShare: Set(Self.types), read: [])
        guard Self.types.allSatisfy({ store.authorizationStatus(for: $0) == .sharingAuthorized }) else {
            throw HKError(.errorAuthorizationDenied)
        }
    }

    /// Sharing status is the one thing HealthKit tells a write-only app. Mixed answers across
    /// the three types count as denied: a recording needs all of them.
    func access() async -> HealthAccess {
        guard HKHealthStore.isHealthDataAvailable() else { return .denied }
        let statuses = Self.types.map { store.authorizationStatus(for: $0) }
        if statuses.allSatisfy({ $0 == .sharingAuthorized }) { return .allowed }
        if statuses.allSatisfy({ $0 == .notDetermined }) { return .notAsked }
        return .denied
    }

    func save(_ export: HealthExport) async throws {
        try await remove(key: export.key)
        try await saveHeartRates(export)
        try await saveBeats(export)
        try await saveSDNN(export)
    }

    func remove(key: String) async throws {
        let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyExternalUUID, allowedValues: [key])
        for type in Self.types {
            _ = try await store.deleteObjects(of: type, predicate: predicate)
        }
    }

    /// One series sample for the whole recording.
    private func saveHeartRates(_ export: HealthExport) async throws {
        guard !export.heartRates.isEmpty else { return }
        let builder = HKQuantitySeriesSampleBuilder(healthStore: store, quantityType: Self.heartRate,
                                                    startDate: Self.date(Double(export.startMs)), device: nil)
        let unit = HKUnit.count().unitDivided(by: .minute())
        do {
            for point in export.heartRates {
                try builder.insert(HKQuantity(unit: unit, doubleValue: Double(point.bpm)), at: Self.date(Double(point.atMs)))
            }
            _ = try await builder.finishSeries(metadata: Self.metadata(export), endDate: Self.date(Double(export.endMs)))
        } catch {
            builder.discard()
            throw error
        }
    }

    /// A heartbeat series holds `maximumCount` beats, so a long night is several, each
    /// starting at its first beat.
    private func saveBeats(_ export: HealthExport) async throws {
        var rest = export.beats[...]
        while let first = rest.first {
            let chunk = rest.prefix(HKHeartbeatSeriesBuilder.maximumCount)
            rest = rest.dropFirst(chunk.count)
            let builder = HKHeartbeatSeriesBuilder(healthStore: store, device: nil, start: Self.date(first.atMs))
            do {
                for beat in chunk {
                    try await builder.addHeartbeat(at: (beat.atMs - first.atMs) / 1000,
                                                   precededByGap: beat.precededByGap || beat == first)
                }
                try await builder.addMetadata(Self.metadata(export))
                _ = try await builder.finishSeries()
            } catch {
                builder.discard()
                throw error
            }
        }
    }

    private func saveSDNN(_ export: HealthExport) async throws {
        guard !export.sdnn.isEmpty else { return }
        let samples = export.sdnn.map { window in
            HKQuantitySample(type: Self.sdnn,
                             quantity: HKQuantity(unit: .secondUnit(with: .milli), doubleValue: window.sdnnMs),
                             start: Self.date(Double(window.startMs)), end: Self.date(Double(window.endMs)),
                             metadata: Self.metadata(export))
        }
        try await store.save(samples)
    }

    private static func metadata(_ export: HealthExport) -> [String: Any] {
        [HKMetadataKeyExternalUUID: export.key]
    }

    private static func date(_ ms: Double) -> Date {
        Date(timeIntervalSince1970: ms / 1000)
    }
}
