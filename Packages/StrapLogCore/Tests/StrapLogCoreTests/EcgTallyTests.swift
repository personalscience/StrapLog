import Testing
@testable import StrapLogCore

@Suite("EcgTally: the live ECG's log line")
struct EcgTallyTests {
    let t0: Int64 = 1_795_089_400_000

    /// A 65-sample half-second batch at 130 Hz starting at strap time `deviceMs`.
    func batch(_ deviceMs: Double) -> [EcgSample] {
        (0..<65).map { EcgSample(deviceNs: UInt64((deviceMs + Double($0) * 1000 / 130) * 1e6), microvolts: 0) }
    }

    /// Feeds `count` half-second batches; `deviceMs` gives each one's strap start time.
    func run(_ count: Int, deviceMs: (Int) -> Double) -> [String] {
        var tally = EcgTally(), trace = EcgTrace(), lines: [String] = []
        for i in 0..<count {
            let at = t0 + Int64(i) * 500
            let b = batch(deviceMs(i))
            trace.add(b, receivedAtMs: at)
            if let line = tally.add(b, receivedAtMs: at, trace: trace) { lines.append(line) }
        }
        return lines
    }

    @Test("a healthy stream logs once per 30 s, its strap clock keeping pace and its trace current")
    func healthy() throws {
        let lines = run(122) { 10_000 + Double($0) * 500 }
        #expect(lines.count == 2)
        let first = try #require(lines.first)
        #expect(first.contains("61 batches, 3965 samples, 0 empty, 0 backwards"))
        #expect(first.contains("strap clock +30492 ms"))
        #expect(first.contains("0 restarts"))
    }

    @Test("a strap clock that stops advancing shows as backwards batches, no strap time and a restarting trace")
    func stuckClock() throws {
        let line = try #require(run(61) { _ in 10_000 }.first)
        #expect(line.contains("60 backwards"))
        #expect(line.contains("strap clock +492 ms"))
        #expect(line.contains("12 restarts"))
    }

    @Test("trace restarts are counted per window")
    func restarts() throws {
        // Every tenth batch arrives with the strap clock 5 s ahead: two restarts each time.
        let line = try #require(run(61) { 10_000 + Double($0) * 500 + ($0 % 10 == 5 ? 5_000 : 0) }.first)
        #expect(line.contains("12 restarts"))
    }
}
