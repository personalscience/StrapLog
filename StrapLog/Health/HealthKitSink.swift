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
    private static let types = [heartRate, sdnn]

    /// Throws if Health is missing on this device or the user declined either type: the
    /// request itself succeeds either way.
    func authorize() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HKError(.errorHealthDataUnavailable) }
        try await store.requestAuthorization(toShare: Set(Self.types), read: [])
        guard Self.types.allSatisfy({ store.authorizationStatus(for: $0) == .sharingAuthorized }) else {
            throw HKError(.errorAuthorizationDenied)
        }
    }

    /// Sharing status is the one thing HealthKit tells a write-only app. Mixed answers across
    /// the two types count as denied: a sleep recording needs both.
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
