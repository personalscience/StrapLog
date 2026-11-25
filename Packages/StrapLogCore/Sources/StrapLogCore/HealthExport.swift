import GRDB
import HRVKit

/// What one finished recording contributes to Apple Health (`HealthSink`): the sensor's heart
/// rate and, for a sleep recording, SDNN per window. Apple Health's HRV type is SDNN, and its
/// other sources report short readings, so SDNN is windowed rather than one whole-night number.
/// Only sleep gets it: paced breathing and exercise would not compare with a resting trend.
/// The beats themselves stay in the recording's own file.
public struct HealthExport: Sendable, Equatable {
    /// SDNN windows run from the start; the last one is shorter.
    public static let windowMs: Int64 = 300_000
    /// A window shorter than this (the tail, or a short recording) gets no SDNN.
    public static let minWindowMs: Int64 = 60_000
    /// Clean RR must cover this share of a window for its SDNN to count.
    public static let minCoverage = 0.8

    /// Identifies the recording's samples in Apple Health; survives renames and reimports.
    public var key: String
    public var startMs: Int64
    public var endMs: Int64
    /// Oldest first, strictly increasing.
    public var heartRates: [HealthHeartRate]
    /// Oldest first; empty unless this is a sleep recording with a window that qualifies.
    public var sdnn: [HealthSDNN]

    public static func key(for recording: Recording) -> String {
        "straplog-recording-\(recording.startedAtMs)"
    }

    /// Nil while `recording` is open. `notifications` and `beats` are its rows in order. The
    /// series is cleaned once, with HRVKit's defaults, like `SessionSummary`.
    public init?(recording: Recording, notifications: [HeartNotification], beats: [Beat],
                 cleaner: RRCleaner = RRCleaner()) {
        guard let endMs = recording.endedAtMs else { return nil }
        let startMs = recording.startedAtMs
        key = Self.key(for: recording)
        self.startMs = startMs
        self.endMs = endMs
        // A burst of held notifications shares one receipt time; the series takes the first.
        heartRates = notifications
            .filter { $0.hrBpm > 0 && (startMs...endMs).contains($0.receivedAtMs) }
            .reduce(into: []) { kept, row in
                guard row.receivedAtMs > kept.last?.atMs ?? .min else { return }
                kept.append(HealthHeartRate(atMs: row.receivedAtMs, bpm: row.hrBpm))
            }
        guard ActivityPreset.named(recording.activity).overnight else {
            sdnn = []
            return
        }
        let removed = Set(cleaner.clean(beats.map(\.rrMs)).removedIndices)
        let clean = beats.indices.filter { !removed.contains($0) }.map { beats[$0] }
        sdnn = Self.windows(clean, startMs: startMs, endMs: endMs)
    }

    /// The export for recording `id`; nil if there is none or it is still open.
    public static func load(_ id: Int64, db: Database) throws -> HealthExport? {
        guard let recording = try Recording.fetchOne(db, key: id) else { return nil }
        let notifications = try HeartNotification.filter(sql: "recording_id = ?", arguments: [id])
            .order(sql: "id").fetchAll(db)
        let beats = try Beat.filter(sql: "recording_id = ?", arguments: [id]).order(sql: "id").fetchAll(db)
        return HealthExport(recording: recording, notifications: notifications, beats: beats)
    }

    private static func windows(_ clean: [Beat], startMs: Int64, endMs: Int64) -> [HealthSDNN] {
        var result: [HealthSDNN] = []
        var index = clean.startIndex
        var from = startMs
        while from < endMs {
            let to = min(from + windowMs, endMs)
            var rr: [Double] = []
            // The last window takes a beat ending exactly at the stop.
            while index < clean.endIndex, clean[index].tEndMsEst < to || to == endMs {
                if clean[index].tEndMsEst >= from { rr.append(clean[index].rrMs) }
                index += 1
            }
            if to - from >= minWindowMs, rr.reduce(0, +) >= minCoverage * Double(to - from),
               let sdnn = TimeDomain.sdnn(rr) {
                result.append(HealthSDNN(startMs: from, endMs: to, sdnnMs: sdnn))
            }
            from = to
        }
        return result
    }
}
