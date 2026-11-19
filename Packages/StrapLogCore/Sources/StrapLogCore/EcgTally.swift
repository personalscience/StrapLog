/// A running account of the live ECG for the log, one line every `everyMs` (straplog-sw2: the
/// strip went blank mid-session while the strap kept streaming). The line tells the causes
/// apart: batches stopped coming, the strap's timestamps stopped advancing or ran backwards,
/// the trace kept restarting on a moving strap clock, or the trace was current and the screen
/// was not.
public struct EcgTally: Sendable {
    public static let everyMs: Int64 = 30_000

    private var startMs: Int64?
    private var batches = 0
    private var samples = 0
    private var empty = 0
    /// Batches whose first sample is not after the previous batch's last.
    private var backwards = 0
    private var firstDeviceMs: Double?
    private var lastDeviceMs: Double?
    private var restartsAtStart: Int?

    public init() {}

    /// Counts one batch, already added to `trace`; once `everyMs` has passed since the window
    /// opened, returns its summary line and opens the next.
    public mutating func add(_ batch: [EcgSample], receivedAtMs: Int64, trace: EcgTrace) -> String? {
        let start = startMs ?? receivedAtMs
        startMs = start
        restartsAtStart = restartsAtStart ?? trace.restarts
        batches += 1
        samples += batch.count
        if let first = batch.first, let last = batch.last {
            let firstMs = Double(first.deviceNs) / 1e6
            if let previous = lastDeviceMs, firstMs <= previous { backwards += 1 }
            firstDeviceMs = firstDeviceMs ?? firstMs
            lastDeviceMs = Double(last.deviceNs) / 1e6
        } else {
            empty += 1
        }
        guard receivedAtMs - start >= Self.everyMs else { return nil }
        let strapMs = (lastDeviceMs ?? 0) - (firstDeviceMs ?? 0)
        let newest = trace.newestMs.map { "\(Int(Double(receivedAtMs) - $0)) ms old" } ?? "none"
        let line = "ecg \(receivedAtMs - start) ms: \(batches) batches, \(samples) samples, \(empty) empty, "
            + "\(backwards) backwards; strap clock +\(Int(strapMs)) ms; "
            + "trace newest \(newest), \(trace.restarts - (restartsAtStart ?? 0)) restarts"
        let lastDeviceMs = lastDeviceMs
        self = EcgTally()
        self.lastDeviceMs = lastDeviceMs
        return line
    }
}
