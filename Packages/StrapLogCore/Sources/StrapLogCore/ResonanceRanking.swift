import HRVKit

/// The resonance finder's answer (straplog-9fr.7): a recording's pacer rates ranked by how far
/// heart rate swung with the breath, largest first. The ranking uses swing alone (Rik,
/// 2026-11-15). Runs at the same rate pool their fitted windows, so a rate's swing is the median
/// over all of them.
///
/// The answer is a range, not one rate (straplog-9fr.15): on Rik's runs the top two rates differ
/// by 0.2–0.7 bpm, so every rate within `rangeFraction` of the top swing counts, and so does any
/// rate between them: a swing curve peaking at 4.5 and 5.5 peaks between them too. Sync does not
/// rank; it gates (straplog-9fr.14): a run whose pooled median sync is under `minSync` was barely
/// following the pacer, which shrinks the fast rates' swing, so its answer is not to be kept.
public struct ResonanceRanking: Sendable, Equatable {
    public struct Entry: Sendable, Equatable {
        /// Breaths a minute.
        public let rate: Double
        /// Median fitted swing over the rate's windows (bpm).
        public let swing: Double
        /// Median sync over the same windows, 0–1.
        public let sync: Double
        /// Fitted windows behind the medians.
        public let windows: Int

        public init(rate: Double, swing: Double, sync: Double, windows: Int) {
            self.rate = rate
            self.swing = swing
            self.sync = sync
            self.windows = windows
        }
    }

    /// A rate is in the range when its swing is no more than this fraction below the top swing.
    /// A rate's median swing carries about 9% standard error from step to step (independent
    /// half-steps of Rik's five finder runs differ by a median 12%), so a closer margin than this
    /// is noise (straplog-u0h.1).
    public static let rangeFraction = 0.10
    /// A rate with fewer valid breaths than this, pooled over its runs, is left out: a handful
    /// of windows says nothing about it (straplog-u0h.1). A 2 min step at 4.5 /min, after
    /// settling, leaves about 6.
    public static let minValidBreaths = 6
    /// The lowest pooled median sync for a trustworthy run. Clean runs read 0.84–0.87;
    /// 261117-0438, barely entrained at 7–6 /min, read 0.41.
    public static let minSync = 0.6

    /// Largest swing first; ties go to the faster rate.
    public let entries: [Entry]
    /// Median sync over every fitted window of the run, all rates pooled.
    public let sync: Double

    /// The rate with the largest swing.
    public var best: Entry { entries[0] }

    /// The slowest and fastest rate within `rangeFraction` of the top swing (equal when only
    /// one rate is).
    public var span: ClosedRange<Double> {
        let rates = entries.filter { $0.swing >= best.swing * (1 - Self.rangeFraction) }.map(\.rate)
        return rates.min()!...rates.max()!
    }

    /// Every ranked rate inside `span`, in rank order; never empty.
    public var range: [Entry] { entries.filter { span.contains($0.rate) } }

    /// One rate for the pacer: the ranked rate nearest the middle of `span`, ties to the larger
    /// swing (the earlier entry).
    public var center: Entry {
        let middle = (span.lowerBound + span.upperBound) / 2
        return entries.min { abs($0.rate - middle) < abs($1.rate - middle) }!
    }

    /// Whether the heart followed the pacer well enough for the answer to count.
    public var isReliable: Bool { sync >= Self.minSync }

    /// Nil unless at least two rates have a fitted window: one rate ranks nothing.
    public init?(_ summaries: [RSASummary]) {
        var fits: [Double: [CosinorFit]] = [:]
        var validBreaths: [Double: Int] = [:]
        for s in summaries {
            let rate = s.run.stamp.breathsPerMinute
            fits[rate, default: []] += s.block.fits
            validBreaths[rate, default: 0] += s.block.validBreaths
        }
        let entries = fits.compactMap { rate, fits -> Entry? in
            guard validBreaths[rate, default: 0] >= Self.minValidBreaths,
                  let swing = RSABlock.median(fits.map(\.swing)),
                  let sync = RSABlock.median(fits.map(\.sync)) else { return nil }
            return Entry(rate: rate, swing: swing, sync: sync, windows: fits.count)
        }
        guard entries.count >= 2, let sync = RSABlock.median(fits.values.flatMap { $0 }.map(\.sync)) else {
            return nil
        }
        self.entries = entries.sorted { ($0.swing, $0.rate) > ($1.swing, $1.rate) }
        self.sync = sync
    }

    /// A ranking of `entries` given in any order, with the run's pooled median sync.
    public init(entries: [Entry], sync: Double) {
        self.entries = entries.sorted { ($0.swing, $0.rate) > ($1.swing, $1.rate) }
        self.sync = sync
    }
}
