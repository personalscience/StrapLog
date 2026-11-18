/// Notices when the band's 0x2A37 notifications stop while the link still looks connected.
/// The band notifies about once a second, even off the arm (it sends HR 0), so silence while the
/// app is awake means a lost subscription: ArmLog's live HR froze at one value until relaunch
/// (straplog-ydg.6).
///
/// Silence is counted in *on-time ticks*, not wall-clock time. iOS holds notifications back for
/// 25-52 s after the phone locks and then delivers them in a burst (the H10 export of 2026-11-17),
/// so a wall-clock gap proves nothing. A tick that arrives much later than `tickMs` means the app
/// was suspended: the count resets and that tick is a grace tick, so held-back notifications can
/// land first. `.resubscribe` after `resubscribeAfter` silent on-time ticks, `.reconnect` after
/// `reconnectAfter`. The source calls `reset` on every connect and disconnect.
public struct HeartRateWatchdog: Sendable {
    public enum Action: Sendable, Equatable { case none, resubscribe, reconnect }

    private let tickMs: Int64
    private let resubscribeAfter: Int
    private let reconnectAfter: Int
    private var armed = false
    private var lastTickMs: Int64 = 0
    private var heardSinceTick = false
    private var silentTicks = 0

    public init(tickMs: Int64 = 5_000, resubscribeAfter: Int = 2, reconnectAfter: Int = 4) {
        self.tickMs = tickMs
        self.resubscribeAfter = resubscribeAfter
        self.reconnectAfter = reconnectAfter
    }

    /// Connected, or HR notifications requested: silence counts from here.
    public mutating func started(atMs: Int64) {
        armed = true
        lastTickMs = atMs
        heardSinceTick = false
        silentTicks = 0
    }

    /// One 0x2A37 notification.
    public mutating func received(atMs: Int64) {
        heardSinceTick = true
        silentTicks = 0
    }

    /// Call once per timer tick.
    public mutating func check(atMs: Int64) -> Action {
        guard armed else { return .none }
        let gap = atMs - lastTickMs
        lastTickMs = atMs
        if gap > tickMs * 3 / 2 + 1_000 {
            // The app was suspended: whatever HR it missed is probably queued behind this tick.
            silentTicks = 0
            heardSinceTick = false
            return .none
        }
        if heardSinceTick {
            heardSinceTick = false
            silentTicks = 0
            return .none
        }
        silentTicks += 1
        if silentTicks == reconnectAfter { return .reconnect }
        if silentTicks == resubscribeAfter { return .resubscribe }
        return .none
    }

    public mutating func reset() {
        armed = false
        heardSinceTick = false
        silentTicks = 0
    }
}
