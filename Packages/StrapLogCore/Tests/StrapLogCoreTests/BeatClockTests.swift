import Testing
@testable import StrapLogCore

@Suite("BeatClock")
struct BeatClockTests {
    /// One RR of exactly 1000 ms.
    static let second = 1024

    /// Places `(receivedAtMs, rr1024)` notifications in order; returns every beat's end.
    static func ends(_ notifications: [(Int64, [Int])]) -> [Int64] {
        var clock = BeatClock()
        return notifications.flatMap { clock.place(receivedAtMs: $0.0, rr1024: $0.1) }.map(\.tEndMs)
    }

    /// A beat every second ending at `fromMs + 1000·k`, each received `delayMs(k)` later.
    static func onPace(_ count: Int, fromMs: Int64 = 100_000, delayMs: (Int) -> Int64 = { _ in 0 }) -> [(Int64, [Int])] {
        (0..<count).map { k in (fromMs + 1000 * Int64(k) + delayMs(k), [second]) }
    }

    @Test("the first notification ends at its receipt")
    func first() {
        #expect(Self.ends([(10_000, [800, 1024])]) == [9_000, 10_000])
    }

    @Test("empty notifications place nothing")
    func empty() {
        var clock = BeatClock()
        #expect(clock.place(receivedAtMs: 10_000, rr1024: []).isEmpty)
    }

    @Test("a stalled backlog lands where it belongs: no hole, no stack")
    func stall() {
        // 10 s on pace, then 60 beats held back and delivered 2 ms apart, then on pace again.
        let before = Self.onPace(10)
        let burstAt: Int64 = 100_000 + 70_000
        let burst = (10..<70).map { k in (burstAt + 2 * Int64(k - 10), [Self.second]) }
        let after = (70..<80).map { k in (100_000 + 1000 * Int64(k) + 300, [Self.second]) }
        let ends = Self.ends(before + burst + after)
        #expect(ends == (0..<80).map { 100_000 + 1000 * Int64($0) })
    }

    @Test("a straggler 1.2 s after the last delivery, then a burst: still one backlog")
    func straggler() {
        // Seen 2026-11-18: after a stall, one notification, another 1.2 s later (neither a
        // silence nor a burst), then the rest within milliseconds. The straggler's 15 s delay is
        // outvoted by the window's floor.
        let stallEnd: Int64 = 100_000 + 25_000
        var notes = Self.onPace(10)
        notes.append((stallEnd, [Self.second]))
        notes.append((stallEnd + 1_200, [Self.second]))
        for k in 12..<26 { notes.append((stallEnd + 1_200 + 2 * Int64(k - 11), [Self.second])) }
        for k in 26..<36 { notes.append((100_000 + 1000 * Int64(k), [Self.second])) }
        #expect(Self.ends(notes) == (0..<36).map { 100_000 + 1000 * Int64($0) })
    }

    @Test("delivery jitter: beats end at the smallest delay seen, not at each receipt")
    func jitter() {
        let pattern: [Int64] = [50, 400, 120, 50, 900, 300, 60, 50, 200, 700]
        let ends = Self.ends(Self.onPace(40) { pattern[$0 % pattern.count] })
        // The very first is anchored on its own 50 ms delay; all agree from there.
        #expect(ends == (0..<40).map { 100_050 + 1000 * Int64($0) })
    }

    @Test("a beat cannot end after it was received: an early receipt pulls the chain back")
    func neverAfterReceipt() {
        let notes = Self.onPace(5) { $0 == 0 ? 500 : 0 }
        let ends = Self.ends(notes)
        #expect(ends.first == 100_500)
        #expect(Array(ends.dropFirst()) == (1..<5).map { 100_000 + 1000 * Int64($0) })
        for (end, note) in zip(ends, notes) { #expect(end <= note.0) }
    }

    @Test("a strap clock running 0.1 % short stays pinned to phone time")
    func drift() {
        // True beats 1000 ms apart, but the strap reports 999.0234 ms (1023/1024 s). The floor
        // moves once the window's oldest delay leaves it: about 1 ms a beat times the window.
        let notes = (0..<600).map { k in (Int64(100_000 + 1000 * k), [1023]) }
        let behind = zip(Self.ends(notes), notes).map { $1.0 - $0 }
        #expect(behind.allSatisfy { 0 <= $0 && $0 <= Int64(BeatClock.floorWindow) + 1 })
    }

    @Test("beats the sensor never sent: the chain catches up within the window")
    func lost() {
        // On pace, then 5 s of empty notifications (the armband's dropped RRs), then on pace.
        var notes = Self.onPace(10)
        for k in 10..<15 { notes.append((100_000 + 1000 * Int64(k), [])) }
        for k in 15..<40 { notes.append((100_000 + 1000 * Int64(k), [Self.second])) }
        let ends = Self.ends(notes)
        let resumed = Array(ends.dropFirst(10))
        let expected = (15..<40).map { 100_000 + 1000 * Int64($0) }
        // Early by the lost 5 s at first, never after receipt, exact once the window has turned over.
        #expect(resumed.first == expected.first! - 5_000)
        #expect(Array(resumed.suffix(25 - BeatClock.floorWindow)) == Array(expected.suffix(25 - BeatClock.floorWindow)))
        for (end, want) in zip(resumed, expected) { #expect(end <= want) }
    }

    @Test("the session restarts the clock with each link")
    func resetOnReconnect() async throws {
        let rig = try TestRig()
        try await rig.session.start(name: "link")
        try await rig.play([
            .emit(.connected(deviceId: "A", firmware: nil)),
            .wait(ms: 1000), hr([Self.second]),
            .wait(ms: 1000), hr([Self.second]),
            .emit(.disconnected(reason: "test")),
            .wait(ms: 30_000),
            .emit(.connected(deviceId: "A", firmware: nil)),
            .wait(ms: 1000), hr([Self.second]),
        ])
        let t0 = rig.clock.nowMs() - 33_000
        // Without the restart the last beat would chain on to 3000, as a held-back backlog.
        #expect(try rig.beats().map { $0.tEndMsEst - t0 } == [1000, 2000, 33_000])
    }

    @Test("a resubscribed HR stream starts the clock afresh")
    func resetOnResubscribe() async throws {
        let rig = try TestRig()
        try await rig.session.start(name: "resub")
        try await rig.play([
            .wait(ms: 1000), hr([Self.second]),
            .wait(ms: 12_000), .emit(.diagnostic(SensorEvent.resubscribedNote)),
            .wait(ms: 1000), hr([Self.second]),
        ])
        let t0 = rig.clock.nowMs() - 14_000
        #expect(try rig.beats().map { $0.tEndMsEst - t0 } == [1000, 14_000])
    }
}
