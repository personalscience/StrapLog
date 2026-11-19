/// Decides which `LiveStatus` values reach the display. ActivityKit rate-limits updates, and
/// HR arrives every second, so routine changes go out at most every `minIntervalMs`; a start,
/// a stop, a link, contact or beat-gap change, or a new marker goes out at once. An unchanged
/// status goes out again after `refreshAfterMs`, so a steady HR is not marked stale.
public struct LiveStatusThrottle: Sendable {
    public let minIntervalMs: Int64
    private var shown: LiveStatus?
    private var shownAtMs: Int64?

    /// Default `minIntervalMs`: within the plan's 5–10 s; α1 and RMSSD only change every 20 s.
    public static let defaultMinIntervalMs: Int64 = 10_000
    /// Half of `LiveStatus.staleAfterMs`.
    public static let refreshAfterMs: Int64 = LiveStatus.staleAfterMs / 2

    public init(minIntervalMs: Int64 = LiveStatusThrottle.defaultMinIntervalMs) {
        self.minIntervalMs = minIntervalMs
    }

    /// Whether to show `status` now; records it as shown when true.
    public mutating func admit(_ status: LiveStatus?, atMs: Int64) -> Bool {
        // The first call always goes out, so a launch with no recording ends a leftover activity.
        let refreshDue = status != nil && shownAtMs.map { atMs - $0 >= Self.refreshAfterMs } == true
        guard status != shown || shownAtMs == nil || refreshDue else { return false }
        let due = shownAtMs.map { atMs - $0 >= minIntervalMs } ?? true
        guard due || isUrgent(status) else { return false }
        shown = status
        shownAtMs = atMs
        return true
    }

    private func isUrgent(_ status: LiveStatus?) -> Bool {
        guard let status, let shown else { return true }
        return status.startedAtMs != shown.startedAtMs || status.isRecording != shown.isRecording
            || status.linked != shown.linked
            || status.contact != shown.contact || status.beatGap != shown.beatGap
            || status.markerCount != shown.markerCount
            || status.markers != shown.markers
    }
}
