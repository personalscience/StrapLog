import ChileafKit
import Testing

@Suite("HR-silence watchdog")
struct HeartRateWatchdogTests {
    /// Ticks every 5 s from `from` to `through`, HR arriving each second when `hr` is true.
    private func run(_ dog: inout HeartRateWatchdog, from: Int64, through: Int64, hr: Bool) -> [HeartRateWatchdog.Action] {
        var actions: [HeartRateWatchdog.Action] = []
        for t in stride(from: from, through: through, by: 5_000) {
            if hr { dog.received(atMs: t - 500) }
            actions.append(dog.check(atMs: t))
        }
        return actions
    }

    @Test("Steady notifications never trigger")
    func steady() {
        var dog = HeartRateWatchdog()
        dog.started(atMs: 0)
        let actions = run(&dog, from: 5_000, through: 600_000, hr: true)
        #expect(actions.allSatisfy { $0 == .none })
    }

    @Test("Silence on time resubscribes after 2 ticks, reconnects after 4")
    func escalates() {
        var dog = HeartRateWatchdog()
        dog.started(atMs: 0)
        let actions = run(&dog, from: 5_000, through: 30_000, hr: false)
        #expect(actions == [.none, .resubscribe, .none, .reconnect, .none, .none])
    }

    @Test("HR after a resubscribe returns to normal")
    func recovers() {
        var dog = HeartRateWatchdog()
        dog.started(atMs: 0)
        #expect(run(&dog, from: 5_000, through: 10_000, hr: false) == [.none, .resubscribe])
        dog.received(atMs: 12_000)
        #expect(dog.check(atMs: 15_000) == .none)
        #expect(run(&dog, from: 20_000, through: 25_000, hr: false) == [.none, .resubscribe], "a fresh stall starts over")
    }

    @Test("A suspended app is not a dead subscription (2026-11-17 stall)")
    func suspension() {
        var dog = HeartRateWatchdog()
        dog.started(atMs: 0)
        _ = run(&dog, from: 5_000, through: 20_000, hr: true)
        // Phone locks; iOS holds notifications back and the app is not scheduled for 52 s.
        #expect(dog.check(atMs: 72_000) == .none, "late tick: grace, even though no HR was heard")
        // The held-back burst lands after the wake.
        dog.received(atMs: 72_100)
        #expect(run(&dog, from: 77_000, through: 200_000, hr: true).allSatisfy { $0 == .none })
    }

    @Test("A stall followed by real silence still escalates, from the grace tick")
    func suspensionThenSilence() {
        var dog = HeartRateWatchdog()
        dog.started(atMs: 0)
        #expect(dog.check(atMs: 60_000) == .none)
        #expect(run(&dog, from: 65_000, through: 80_000, hr: false) == [.none, .resubscribe, .none, .reconnect])
    }

    @Test("Idle until started; reset disarms")
    func armed() {
        var dog = HeartRateWatchdog()
        #expect(dog.check(atMs: 100_000) == .none)
        dog.started(atMs: 0)
        dog.reset()
        #expect(dog.check(atMs: 100_000) == .none)
    }
}
