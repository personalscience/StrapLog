/// Decides when a `LinkProblem` should buzz: once when beats stop flowing during a recording,
/// not again while they stay stopped (a contact loss that turns into a disconnect buzzes once),
/// and never for the state a display first sees (a resumed recording still reconnecting).
/// Overnight recordings never buzz: a dropped strap is not worth waking the sleeper.
/// Problems in `ignored` never buzz and count as no problem, so a later one still does
/// (ArmLog ignores `.beatGap`: the armband drops beats too often for it to mean anything).
public struct LinkAlarm: Sendable {
    private let ignored: Set<LinkProblem>
    private var recording: Int64?
    private var problem: LinkProblem?

    public init(ignoring ignored: Set<LinkProblem> = []) {
        self.ignored = ignored
    }

    /// The problem to alert on now, if any. `status` nil means idle.
    public mutating func update(_ status: LiveStatus?, isStale: Bool = false) -> LinkProblem? {
        guard let status else {
            recording = nil
            problem = nil
            return nil
        }
        let now = status.problem(isStale: isStale).flatMap { ignored.contains($0) ? nil : $0 }
        defer {
            recording = status.startedAtMs
            problem = now
        }
        guard recording == status.startedAtMs, problem == nil,
              !ActivityPreset.named(status.activity).overnight else { return nil }
        return now
    }
}
