/// One heart-rate reading of a `HealthExport`, as the sensor reported it.
public struct HealthHeartRate: Sendable, Equatable {
    public var atMs: Int64
    public var bpm: Int

    public init(atMs: Int64, bpm: Int) {
        self.atMs = atMs
        self.bpm = bpm
    }
}
