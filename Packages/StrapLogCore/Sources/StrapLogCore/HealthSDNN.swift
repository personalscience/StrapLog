/// SDNN of the clean beats in one window of a `HealthExport`.
public struct HealthSDNN: Sendable, Equatable {
    public var startMs: Int64
    public var endMs: Int64
    public var sdnnMs: Double

    public init(startMs: Int64, endMs: Int64, sdnnMs: Double) {
        self.startMs = startMs
        self.endMs = endMs
        self.sdnnMs = sdnnMs
    }
}
