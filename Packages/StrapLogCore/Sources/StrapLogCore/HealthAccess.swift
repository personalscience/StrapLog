/// Whether the user lets the app write to Apple Health, as far as `HealthSink` can tell.
public enum HealthAccess: Sendable, Equatable {
    /// Never asked: the first switch-on shows the system's permission sheet.
    case notAsked
    case allowed
    /// Refused, or Health is missing on this device; only the Health app can change it.
    case denied
}
