/// Where `RecorderModel` sends finished recordings: the app's Apple Health writer. A protocol so
/// the package stays free of HealthKit and the model's exporting is testable on macOS.
public protocol HealthSink: Sendable {
    /// Asks the user for write access. Call in the foreground, when they turn the export on.
    func authorize() async throws
    /// Whether writing is allowed right now; the user can change it in the Health app at any time.
    func access() async -> HealthAccess
    /// Writes `export`, replacing anything saved before under the same `HealthExport.key`.
    func save(_ export: HealthExport) async throws
    /// Removes everything saved under `key`; nothing saved is not an error.
    func remove(key: String) async throws
}
