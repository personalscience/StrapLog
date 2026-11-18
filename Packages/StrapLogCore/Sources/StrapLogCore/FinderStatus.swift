import GRDB

/// Where the resonance finder stands (straplog-u0h.4): the pooled estimate, whether it has
/// settled, and what became of every recent finder run. Read from the finder recordings in the
/// database and cached by `RecorderModel.finder`, because it replays up to `scanLimit`
/// recordings.
public struct FinderStatus: Sendable, Equatable {
    /// What became of one finder run.
    public enum Verdict: Sendable, Equatable {
        case counted
        /// No closing marker: aborted, or the app was killed.
        case stoppedEarly
        /// Fewer than two rates with enough valid breaths (`ResonanceRanking`).
        case unranked
        /// The heart barely followed the pacer; carries the run's sync, 0–1.
        case lowSync(Double)
        /// Reliable, but older than the newest `ResonanceEstimate.maxRuns`.
        case superseded

        /// Why the run does not count, e.g. `heart rate barely followed the breath (sync 41%)`; nil when it counts.
        public var reason: String? {
            switch self {
            case .counted: nil
            case .stoppedEarly: "stopped before the end"
            case .unranked: "too few breaths measured"
            case .lowSync(let sync): "heart rate barely followed the breath (sync \(Int((max(0, sync) * 100).rounded()))%)"
            case .superseded: "older than the newest \(ResonanceEstimate.maxRuns) runs"
            }
        }
    }

    /// One finished or stopped finder recording.
    public struct Run: Sendable, Equatable {
        public let recordingId: Int64
        public let foundAtMs: Int64
        public let tzOffsetS: Int
        public let isSweep: Bool
        public let verdict: Verdict

        public init(recordingId: Int64, foundAtMs: Int64, tzOffsetS: Int, isSweep: Bool, verdict: Verdict) {
            self.recordingId = recordingId
            self.foundAtMs = foundAtMs
            self.tzOffsetS = tzOffsetS
            self.isSweep = isSweep
            self.verdict = verdict
        }
    }

    /// The recordings read at most: the newest runs, enough for `ResonanceEstimate.maxRuns` and
    /// the settled check even when a few were dropped.
    public static let scanLimit = 16

    public static let empty = FinderStatus(estimate: nil, isSettled: false, runs: [])

    public let estimate: ResonanceEstimate?
    public let isSettled: Bool
    /// Newest first.
    public let runs: [Run]

    /// The script to offer next: the sweep until there is an estimate, then a re-check around it.
    public var nextScript: TrainingScript {
        estimate.map { .recheck(around: $0.rate) } ?? .resonance
    }

    /// The run recorded as `recordingId`, if it is among the newest.
    public func run(recording recordingId: Int64) -> Run? {
        runs.first { $0.recordingId == recordingId }
    }

    /// One recording's raw reading, before it is judged against the others.
    struct Candidate: Sendable, Equatable {
        let recordingId: Int64
        let foundAtMs: Int64
        let tzOffsetS: Int
        let isSweep: Bool
        let completed: Bool
        let ranking: ResonanceRanking?
    }

    private init(estimate: ResonanceEstimate?, isSettled: Bool, runs: [Run]) {
        self.estimate = estimate
        self.isSettled = isSettled
        self.runs = runs
    }

    /// `candidates` newest first.
    init(_ candidates: [Candidate]) {
        let reliable = candidates.filter { $0.completed && $0.ranking?.isReliable == true }
        let pooled = Set(reliable.prefix(ResonanceEstimate.maxRuns).map(\.recordingId))
        let estimateRuns = reliable.compactMap { c in
            c.ranking.map { ResonanceEstimate.Run(ranking: $0, foundAtMs: c.foundAtMs, tzOffsetS: c.tzOffsetS, isSweep: c.isSweep) }
        }
        estimate = ResonanceEstimate(estimateRuns)
        isSettled = ResonanceEstimate.isSettled(estimateRuns)
        runs = candidates.map { c in
            let verdict: Verdict = if !c.completed { .stoppedEarly }
            else if let ranking = c.ranking { pooled.contains(c.recordingId) ? .counted
                : ranking.isReliable ? .superseded : .lowSync(ranking.sync) }
            else { .unranked }
            return Run(recordingId: c.recordingId, foundAtMs: c.foundAtMs, tzOffsetS: c.tzOffsetS, isSweep: c.isSweep,
                       verdict: verdict)
        }
    }

    /// The newest `scanLimit` finder recordings in `db`, found by their opening marker
    /// (`training`, noted `resonance …`: the sweep and the re-check) and finished. A run needs
    /// its closing marker to count.
    public static func load(db: Database) throws -> FinderStatus {
        let rows = try Row.fetchAll(db, sql: """
            SELECT r.id, r.started_at_ms, r.tz_offset_s, e.note LIKE ? AS sweep,
                   EXISTS (SELECT 1 FROM event x WHERE x.recording_id = r.id AND x.kind = 'marker' AND x.label = ?) AS done
            FROM recording r JOIN event e ON e.recording_id = r.id
            WHERE e.kind = 'marker' AND e.label = ? AND e.note LIKE ? AND r.ended_at_ms IS NOT NULL
            ORDER BY r.started_at_ms DESC LIMIT ?
            """, arguments: [TrainingScript.resonance.name + " v%", TrainingScript.endLabel, TrainingScript.introLabel,
                             TrainingScript.resonance.name + " %", scanLimit])
        var candidates: [Candidate] = []
        for row in rows {
            let id: Int64 = row["id"], completed: Bool = row["done"]
            let ranking = completed ? try RecordingDetail.load(id, db: db)?.resonance : nil
            candidates.append(Candidate(recordingId: id, foundAtMs: row["started_at_ms"], tzOffsetS: row["tz_offset_s"],
                                        isSweep: row["sweep"], completed: completed, ranking: ranking))
        }
        return FinderStatus(candidates)
    }
}
