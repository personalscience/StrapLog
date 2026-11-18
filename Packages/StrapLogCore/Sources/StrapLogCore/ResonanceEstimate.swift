import GRDB
import HRVKit

/// Your resonance rate pooled across finder runs (straplog-u0h.2). One run's answer moves 0.5–1
/// /min from day to day because the swing curve is flat near its top, so the estimate takes the
/// most recent `maxRuns` reliable finder recordings together: each run's swings are first
/// normalised to that run's own top swing (1 = its best rate), so a run with a big swing does not
/// outweigh a quiet one, then each rate's median over the runs that measured it is ranked like a
/// single run (`ResonanceRanking`: the range within `rangeFraction` of the top, its center).
/// No table: the recordings are the store, and `SnapshotImport` brings them back; `FinderStatus`
/// reads them.
public struct ResonanceEstimate: Sendable, Equatable {
    /// One finder run's contribution: its ranking and when and where its recording started.
    public struct Run: Sendable, Equatable {
        public let ranking: ResonanceRanking
        public let foundAtMs: Int64
        public let tzOffsetS: Int
        /// Whether it swept the whole range (`TrainingScript.resonance`), not a re-check of three rates.
        public let isSweep: Bool

        public init(ranking: ResonanceRanking, foundAtMs: Int64, tzOffsetS: Int, isSweep: Bool = true) {
            self.ranking = ranking
            self.foundAtMs = foundAtMs
            self.tzOffsetS = tzOffsetS
            self.isSweep = isSweep
        }
    }

    /// Runs pooled at most; the older ones no longer describe you.
    public static let maxRuns = 8

    /// The pooled curve: each entry's swing is the median share of its run's top swing.
    public let pooled: ResonanceRanking
    /// Runs behind it.
    public let runs: Int
    /// When the latest of them started (Unix ms UTC), and that recording's UTC offset.
    public let foundAtMs: Int64
    public let tzOffsetS: Int

    /// The rate to pace at: the middle of `range`.
    public var rate: Double { pooled.center.rate }
    /// The slowest and fastest rate within `ResonanceRanking.rangeFraction` of the top.
    public var range: ClosedRange<Double> { pooled.span }

    /// `runs` newest first. Runs whose heart barely followed the pacer do not count, and only the
    /// newest `maxRuns` of the rest do. Nil when none is left or the pooled curve ranks fewer
    /// than two rates.
    public init?(_ runs: [Run]) {
        let used = Array(runs.lazy.filter(\.ranking.isReliable).prefix(Self.maxRuns))
        guard let latest = used.first else { return nil }
        var shares: [Double: [Double]] = [:], syncs: [Double: [Double]] = [:], windows: [Double: Int] = [:]
        for run in used {
            let top = run.ranking.best.swing
            guard top > 0 else { continue }
            for e in run.ranking.entries {
                shares[e.rate, default: []].append(e.swing / top)
                syncs[e.rate, default: []].append(e.sync)
                windows[e.rate, default: 0] += e.windows
            }
        }
        let entries = shares.compactMap { rate, share -> ResonanceRanking.Entry? in
            guard let swing = RSABlock.median(share), let sync = RSABlock.median(syncs[rate] ?? []) else { return nil }
            return .init(rate: rate, swing: swing, sync: sync, windows: windows[rate] ?? 0)
        }
        guard entries.count >= 2, let sync = RSABlock.median(used.map(\.ranking.sync)) else { return nil }
        pooled = ResonanceRanking(entries: entries, sync: sync)
        self.runs = used.count
        foundAtMs = latest.foundAtMs
        tzOffsetS = latest.tzOffsetS
    }

    /// Runs that leave the rate unchanged before the app says it is settled and stops prompting.
    public static let settledAfterRuns = 3

    /// Whether the last three runs left the pooled rate where it was: the estimate after each of
    /// them, and before the first, all give one rate (straplog-u0h.3). Needs four reliable runs,
    /// one of them a full sweep: a re-check normalises to its own top of three rates, so
    /// re-checks alone could agree with each other without ever seeing the rest of the curve.
    /// `runs` newest first.
    static func isSettled(_ runs: [Run]) -> Bool {
        let reliable = runs.filter(\.ranking.isReliable)
        guard reliable.count > settledAfterRuns, reliable.prefix(settledAfterRuns + 1).contains(where: \.isSweep)
        else { return false }
        let rates = (0...settledAfterRuns).map { ResonanceEstimate(Array(reliable.dropFirst($0)))?.rate }
        return rates.allSatisfy { $0 != nil && $0 == rates[0] }
    }

    /// The estimate on one line, e.g. `5.0 /min (4.5–5.5) · 5 runs`.
    public var summary: String {
        let span = range.lowerBound == range.upperBound ? "" : String(format: " (%.1f–%.1f)", range.lowerBound, range.upperBound)
        return String(format: "%.1f /min", rate) + span + " · \(runs) " + (runs == 1 ? "run" : "runs")
    }
}
