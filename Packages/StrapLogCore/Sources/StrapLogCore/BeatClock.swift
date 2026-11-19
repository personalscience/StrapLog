/// Times beats across HR notifications. Neither sensor stamps its beats, and iOS can hold a
/// backgrounded app's notifications for a minute or more, then deliver them in one burst
/// (straplog-80h.16). Anchoring each notification on its own receipt stacks such a backlog at
/// the burst and leaves a hole where it belongs; here beats chain on from the previous beat
/// instead, by their RRs.
///
/// The chain stays pinned to phone time: a beat cannot end after it was received, and while
/// notifications arrive on pace the chain is moved up to the smallest delivery delay seen over
/// the last `floorWindow` of them. That absorbs the strap's clock drift (the H10's RRs run about
/// 0.1 % short of the phone's clock) and beats the sensor never sent (the armband drops some),
/// while a burst, or the first notification after a silence, rides the chain unmoved.
public struct BeatClock: Sendable {
    /// No notification for longer than this, then one: delivery stalled and the beats were held.
    public static let silenceMs: Int64 = 3_000
    /// On-pace notifications whose smallest delivery delay pins the chain.
    public static let floorWindow = 10

    private var lastEndMs: Int64?
    private var lastReceivedAtMs: Int64?
    /// Receipt minus placed end, for the latest on-pace notifications.
    private var delays: [Int64] = []

    public init() {}

    /// The notification's beats, oldest first. Every notification goes through, empty ones too:
    /// their arrival is what tells a stall from beats the sensor did not send.
    public mutating func place(receivedAtMs: Int64, rr1024: [Int]) -> [TimedBeat] {
        defer { lastReceivedAtMs = receivedAtMs }
        guard !rr1024.isEmpty else { return [] }
        let endMs = endMs(receivedAtMs: receivedAtMs, spanMs: Int64(BeatTiming.ms(fromRR1024: rr1024.reduce(0, +)).rounded()))
        lastEndMs = endMs
        return BeatTiming.beats(endingAtMs: endMs, rr1024: rr1024)
    }

    /// When the notification's last beat ended.
    private mutating func endMs(receivedAtMs: Int64, spanMs: Int64) -> Int64 {
        guard let lastEndMs, let lastReceivedAtMs else {
            delays = [0]
            return receivedAtMs
        }
        var endMs = lastEndMs + spanMs
        if endMs > receivedAtMs {
            move(by: receivedAtMs - endMs)
            endMs = receivedAtMs
        }
        let sinceMs = receivedAtMs - lastReceivedAtMs
        let heldBack = sinceMs > Self.silenceMs || 2 * sinceMs < spanMs
        guard !heldBack else { return endMs }
        delays = Array((delays + [receivedAtMs - endMs]).suffix(Self.floorWindow))
        let floorMs = delays.min() ?? 0
        move(by: floorMs)
        return endMs + floorMs
    }

    /// The chain moves later by `ms`; the remembered delays shrink by as much.
    private mutating func move(by ms: Int64) {
        delays = delays.map { $0 - ms }
    }
}
