import Foundation
import GRDB

/// Your resonance rate (straplog-9fr.11): the center of the pooled finder estimate
/// (`ResonanceEstimate.rate`), or the one picked with 'Use X/min', with when its recording
/// started. Kept in `UserDefaults` (`PacerSettings.resonanceKey`), not the database: it is a
/// setting and a cache of the estimate, which the finder recordings in the database hold. With
/// none kept, the estimate supplies it, so runs from before it was kept, or restored from
/// snapshots, still count.
public struct ResonanceResult: Codable, Sendable, Equatable {
    /// Breaths a minute.
    public let rate: Double
    /// When the recording that found it started (Unix ms UTC).
    public let foundAtMs: Int64
    /// That recording's UTC offset, so the date reads as it did where it was found.
    public let tzOffsetS: Int

    public init(rate: Double, foundAtMs: Int64, tzOffsetS: Int) {
        self.rate = rate
        self.foundAtMs = foundAtMs
        self.tzOffsetS = tzOffsetS
    }

    /// The center rate of `detail`'s ranking; nil when it ranks nothing or is not reliable.
    public init?(_ detail: RecordingDetail) {
        self.init(detail.resonance, foundAtMs: detail.recording.startedAtMs, tzOffsetS: detail.recording.tzOffsetS)
    }

    /// The pooled estimate's rate, with when its latest run started.
    public init(_ estimate: ResonanceEstimate) {
        self.init(rate: estimate.rate, foundAtMs: estimate.foundAtMs, tzOffsetS: estimate.tzOffsetS)
    }

    /// The center rate of `ranking`; nil when there is none or it is not reliable (low sync,
    /// straplog-9fr.14), so such a run is never kept, found or offered for the pacer.
    init?(_ ranking: ResonanceRanking?, foundAtMs: Int64, tzOffsetS: Int) {
        guard let ranking, ranking.isReliable else { return nil }
        self.init(rate: ranking.center.rate, foundAtMs: foundAtMs, tzOffsetS: tzOffsetS)
    }

    /// Nil when missing or unreadable.
    public static func load(from defaults: UserDefaults) -> ResonanceResult? {
        defaults.data(forKey: PacerSettings.resonanceKey).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(self), forKey: PacerSettings.resonanceKey)
    }
}
