import GRDB
import HRVKit

/// Your resonance rate pooled across finder runs (straplog-u0h.2). One run's answer moves 0.5–1
/// /min from day to day because the swing curve is flat near its top, so the estimate takes the
/// most recent `maxRuns` reliable finder recordings together: each run's swings are first
/// normalised to that run's own top swing (1 = its best rate), so a run with a big swing does not
/// outweigh a quiet one, then each rate's median over the runs that measured it is ranked like a
/// single run (`ResonanceRanking`: the range within `rangeFraction` of the top, its center).
/// No table: the recordings are the store, and `SnapshotImport` brings them back.
public struct ResonanceEstimate: Sendable, Equatable {
    /// One finder run's contribution: its ranking and when and where its recording started.
    public struct Run: Sendable, Equatable {
        public let ranking: ResonanceRanking
        public let foundAtMs: Int64
        public let tzOffsetS: Int

        public init(ranking: ResonanceRanking, foundAtMs: Int64, tzOffsetS: Int) {
            self.ranking = ranking
            self.foundAtMs = foundAtMs
            self.tzOffsetS = tzOffsetS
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

    /// The estimate from every finished resonance-finder recording in `db`; nil when none ranks
    /// reliably.
    public static func load(db: Database) throws -> ResonanceEstimate? {
        ResonanceEstimate(try reliableRuns(db: db, limit: maxRuns))
    }

    /// Whether the last three runs left the pooled rate where it was: the estimate after each of
    /// them, and before the first, all give one rate (straplog-u0h.3). Needs four reliable runs.
    public static func isSettled(db: Database) throws -> Bool {
        isSettled(try reliableRuns(db: db, limit: maxRuns + settledAfterRuns))
    }

    /// Runs that leave the rate unchanged before the app says it is settled and stops prompting.
    public static let settledAfterRuns = 3

    /// `runs` newest first, reliable ones only.
    static func isSettled(_ runs: [Run]) -> Bool {
        let reliable = runs.filter(\.ranking.isReliable)
        guard reliable.count > settledAfterRuns else { return false }
        let rates = (0...settledAfterRuns).map { ResonanceEstimate(Array(reliable.dropFirst($0)))?.rate }
        return rates.allSatisfy { $0 != nil && $0 == rates[0] }
    }

    /// The newest `limit` reliable runs among the finished finder recordings in `db`, found by
    /// their opening marker (`training`, noted `resonance …`: the sweep and the re-check).
    private static func reliableRuns(db: Database, limit: Int) throws -> [Run] {
        let ids = try Int64.fetchAll(db, sql: """
            SELECT r.id FROM recording r JOIN event e ON e.recording_id = r.id
            WHERE e.kind = 'marker' AND e.label = ? AND e.note LIKE ? AND r.ended_at_ms IS NOT NULL
            ORDER BY r.started_at_ms DESC
            """, arguments: [TrainingScript.introLabel, TrainingScript.resonance.name + " %"])
        var runs: [Run] = []
        for id in ids {
            guard let detail = try RecordingDetail.load(id, db: db), let ranking = detail.resonance,
                  ranking.isReliable else { continue }
            runs.append(Run(ranking: ranking, foundAtMs: detail.recording.startedAtMs,
                            tzOffsetS: detail.recording.tzOffsetS))
            if runs.count == limit { break }
        }
        return runs
    }
}
