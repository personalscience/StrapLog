/// One heartbeat of a `HealthExport`. The time from the beat before it is a clean RR interval,
/// unless `precededByGap`: then the beats between were lost or removed as artifacts.
public struct HealthBeat: Sendable, Equatable {
    /// Epoch ms. Fractional because a beat after a gap has its onset, its end minus its RR.
    public var atMs: Double
    public var precededByGap: Bool

    public init(atMs: Double, precededByGap: Bool) {
        self.atMs = atMs
        self.precededByGap = precededByGap
    }
}
