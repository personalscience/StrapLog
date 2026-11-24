import GRDB

/// Everything the recording detail screen shows for one past recording, read in one pass.
public struct RecordingDetail: Sendable {
    public var recording: Recording
    /// Oldest first.
    public var markers: [RecordingEvent]
    public var summary: SessionSummary
    /// One per pacer run, oldest first; empty when the pacer never ran.
    public var rsa: [RSASummary]
    /// The pacer rates ranked by swing; nil with fewer than two rates (`ResonanceRanking`).
    public var resonance: ResonanceRanking? { ResonanceRanking(rsa.filter { !isWarmUp($0.run) }) }

    /// Whether `run` began under the warm-up step's marker, the latest script step's marker
    /// before it (`TrainingScript.warmUpLabel`): a warm-up is paced but not scored. A marker you
    /// added by hand during the lead-in does not hide the step.
    func isWarmUp(_ run: PacerRun) -> Bool {
        markers.last { $0.atMs <= run.startMs && TrainingScript.isFinderStep(label: $0.label) }?.label
            == TrainingScript.warmUpLabel
    }
    /// The beats replayed through the live analysis, so the detail chart draws what the
    /// recording screen drew. Keeps the whole recording, however long.
    public var live: LiveMetrics

    public var id: Int64 { recording.id ?? 0 }

    /// Where the chart ends: the stop, or the last beat of an open recording.
    public var endMs: Int64 {
        recording.endedAtMs ?? live.rrHistory.last?.atMs ?? recording.startedAtMs
    }

    /// Nil if there is no recording `id`.
    public static func load(_ id: Int64, db: Database) throws -> RecordingDetail? {
        guard let recording = try Recording.fetchOne(db, key: id) else { return nil }
        let beats = try Beat.filter(sql: "recording_id = ?", arguments: [id]).order(sql: "id").fetchAll(db)
        let motion = try MotionSecond.filter(sql: "recording_id = ?", arguments: [id])
            .order(sql: "second_ms").fetchAll(db)
        let markers = try RecordingEvent.fetchAll(db, sql: """
            SELECT * FROM event WHERE recording_id = ? AND kind = 'marker' ORDER BY at_ms, id
            """, arguments: [id])
        let pacerEvents = try RecordingEvent.fetchAll(db, sql: """
            SELECT * FROM event WHERE recording_id = ? AND kind IN ('pacer_start', 'pacer_stop') ORDER BY at_ms, id
            """, arguments: [id])
        var live = LiveMetrics(historySpanMs: .max)
        for beat in beats { live.add(beat) }
        return RecordingDetail(recording: recording, markers: markers,
                               summary: SessionSummary(recording, beats: beats,
                                                       coverage: try Coverage.of(recording: id, db: db),
                                                       motion: motion),
                               rsa: RSASummary.of(recording, events: pacerEvents, beats: beats),
                               live: live)
    }
}
