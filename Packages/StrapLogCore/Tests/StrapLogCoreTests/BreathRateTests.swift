import Foundation
import Testing
@testable import StrapLogCore

@Suite("BreathRate")
struct BreathRateTests {
    /// The fixture's per-window reference from the prototype (`numpy` FFT, 2048-point zero pad).
    struct Expected: Decodable {
        struct Windows: Decodable { let window_per_minute: [Double]; let window_peak_share: [Double] }
        let expected: Windows
    }

    @Test("unpaced sleep on the chest: every window matches the numpy prototype")
    func sleepParity() throws {
        let fixture = try BreathFixture.load("breath-rate-sleep")
        let expected = try JSONDecoder().decode(Expected.self, from: Data(contentsOf: RRFixture.url("breath-rate-sleep"))).expected
        let windows = BreathRate.windows(fixture.motion)
        try #require(windows.count == expected.window_per_minute.count)
        for (w, (rate, share)) in zip(windows, zip(expected.window_per_minute, expected.window_peak_share)) {
            // The prototype's bins are 0.029/min apart, these 0.05.
            #expect(abs(w.perMinute - rate) <= 0.06, "\(w.perMinute) vs \(rate)")
            #expect(abs(w.peakShare - share) <= 0.03, "\(w.peakShare) vs \(share)")
        }
        let rate = try #require(BreathRate(fixture.motion))
        #expect(rate.windows == 9 && rate.ofWindows == 9)
        #expect(abs(rate.perMinute - 12.74) < 0.1)
        #expect(rate.lowQuartile <= rate.perMinute && rate.perMinute <= rate.highQuartile)
    }

    @Test("a recorded 6/min paced session reads 6/min")
    func paced() throws {
        let rate = try #require(BreathRate(try BreathFixture.load("breathing-motion").motion))
        #expect(abs(rate.perMinute - 6) <= 0.2, "\(rate.perMinute)")
    }

    @Test("noise with no breath in it gives no rate")
    func noise() {
        var seed: UInt64 = 42
        func jitter() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31) * 20 - 10
        }
        let motion = (0..<600).map { i in
            MotionSecond(recordingId: 1, secondMs: Int64(i) * 1000, rmsMg: 0,
                         gxMg: jitter(), gyMg: jitter(), gzMg: 1000 + jitter(), n: 25)
        }
        #expect(BreathRate.windows(motion).allSatisfy { !$0.counts })
        #expect(BreathRate(motion) == nil)
    }

    @Test("a synthetic 15/min tilt with dropped seconds: gaps are bridged")
    func gaps() throws {
        let motion = (0..<300).filter { $0 % 17 != 5 }.map { i in
            let swing = 30 * sin(2 * .pi * 15 / 60 * Double(i))
            return MotionSecond(recordingId: 1, secondMs: Int64(i) * 1000, rmsMg: 0,
                                gxMg: swing * 0.8, gyMg: swing * 0.6, gzMg: 1000, n: 25)
        }
        let rate = try #require(BreathRate(motion))
        #expect(abs(rate.perMinute - 15) <= 0.05)
    }

    @Test("a few clear minutes in a session of noise give no rate")
    func mostlyNoise() throws {
        var seed: UInt64 = 7
        func jitter() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31) * 20 - 10
        }
        let clear = try BreathFixture.load("breath-rate-sleep").motion
        let end = clear.last!.secondMs
        let noise = (1...1800).map { i in
            MotionSecond(recordingId: 1, secondMs: end + Int64(i) * 1000, rmsMg: 0,
                         gxMg: jitter(), gyMg: jitter(), gzMg: 1000 + jitter(), n: 25)
        }
        #expect(BreathRate(clear) != nil)
        #expect(BreathRate(clear + noise) == nil)
    }

    @Test("under three minutes that count gives no rate")
    func tooShort() throws {
        let motion = try BreathFixture.load("breath-rate-sleep").motion.prefix(150)
        #expect(BreathRate.windows(Array(motion)).count == 1)
        #expect(BreathRate(Array(motion)) == nil)
    }
}
