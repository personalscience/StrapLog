import HRVKit
import Testing
@testable import StrapLogCore

/// The resonance finder's ranking of pacer rates by swing (straplog-9fr.7).
@Suite("ResonanceRanking")
struct ResonanceRankingTests {
    /// The calibration fixture's followed steps (no holds, no settle), as `RSASummary`s.
    static func followed() throws -> [RSASummary] {
        let fx = try RSAFixture.load()
        let expected = try RSASummaryTests.Expected.load().filter { $0.label.hasPrefix("follow_") }
        let runs = expected.map {
            PacerRun(stamp: PacerStamp(breathsPerMinute: $0.rate, inhaleS: 30 / $0.rate, exhaleS: 30 / $0.rate,
                                       t0Ms: $0.t0_ms),
                     startMs: $0.start_ms, stopMs: $0.stop_ms)
        }
        return RSASummary.of(runs, tEndMs: fx.t_end_ms.map { Int64($0) }, rrMs: fx.rr_ms)
    }

    @Test("on the calibration fixture the slow rates beat 8, and 10 comes last")
    func calibration() throws {
        let ranking = try #require(ResonanceRanking(try Self.followed()))
        let rates = ranking.entries.map(\.rate)
        #expect(Set(rates) == [4.5, 6, 8, 10])
        #expect([4.5, 6].contains(ranking.best.rate))
        #expect(Array(rates.suffix(2)) == [8, 10])
        #expect(ranking.entries.map(\.swing) == ranking.entries.map(\.swing).sorted(by: >))
    }

    @Test("runs at one rate pool their windows; one rate alone ranks nothing")
    func pooling() throws {
        let followed = try Self.followed()
        let six = followed.filter { $0.run.stamp.breathsPerMinute == 6 }
        #expect(ResonanceRanking(six + six) == nil)
        let ranking = try #require(ResonanceRanking(followed + six))
        let entry = try #require(ranking.entries.first { $0.rate == 6 })
        #expect(entry.windows == 2 * six.reduce(0) { $0 + $1.block.fits.count })
        #expect(ResonanceRanking([]) == nil)
    }

    /// Per-rate (rate, swing, sync, windows) and pooled median sync of Rik's four finder runs
    /// (straplog-py `rsa()` on the exports).
    static func run(_ rows: [(Double, Double, Double, Int)], sync: Double) -> ResonanceRanking {
        ResonanceRanking(entries: rows.map { .init(rate: $0.0, swing: $0.1, sync: $0.2, windows: $0.3) }, sync: sync)
    }
    static let run1528 = run([(7, 10.10, 0.87, 8), (6.5, 11.54, 0.83, 7), (6, 12.05, 0.91, 7),
                              (5.5, 14.61, 0.67, 6), (5, 13.41, 0.87, 6), (4.5, 13.92, 0.76, 4)], sync: 0.87)
    static let run1647 = run([(7, 7.27, 0.87, 8), (6.5, 7.37, 0.79, 7), (6, 7.61, 0.83, 7),
                              (5.5, 8.35, 0.89, 6), (5, 8.57, 0.85, 5), (4.5, 6.90, 0.78, 4)], sync: 0.84)
    static let run2030 = run([(7, 9.38, 0.82, 8), (6.5, 9.97, 0.87, 7), (6, 8.82, 0.92, 6),
                              (5.5, 7.17, 0.84, 6), (5, 8.37, 0.81, 5), (4.5, 6.72, 0.81, 4)], sync: 0.85)
    static let run0438 = run([(7, 4.65, 0.24, 8), (6.5, 4.69, 0.19, 7), (6, 5.45, 0.38, 7),
                              (5.5, 8.60, 0.43, 6), (5, 11.05, 0.70, 5), (4.5, 10.72, 0.51, 4)], sync: 0.41)

    @Test("the answer spans the rates within 10% of the top swing and those between, with a center rate for the pacer")
    func range() {
        #expect(Self.run1528.span == 4.5...5.5, "4.5 at 95% of 5.5's swing")
        #expect(Self.run1528.range.map(\.rate) == [5.5, 4.5, 5], "5 at 92% is inside the span, so in range")
        #expect(Self.run1528.range.contains(Self.run1528.center), "the kept rate is always in the range")
        #expect(Self.run1528.center.rate == 5, "the middle of 4.5–5.5")
        #expect(Self.run1647.span == 5...5.5)
        #expect(Self.run1647.center.rate == 5, "5 and 5.5 tie for the middle; 5 swung more")
        #expect(Self.run2030.span == 6.5...7, "7 at 94% is in; 6 at 88% stays out")
        #expect(Self.run2030.center.rate == 6.5, "6.5 and 7 tie for the middle; 6.5 swung more")
        #expect(Self.run1647.range.map(\.rate) == [5, 5.5])
        #expect(Self.run2030.range.map(\.rate) == [6.5, 7])
    }

    @Test("a rate with under 6 valid breaths is left out; two rates are still needed")
    func fewBreaths() throws {
        let followed = try Self.followed()
        let full = try #require(ResonanceRanking(followed))
        let few = followed.map { s -> RSASummary in
            guard s.run.stamp.breathsPerMinute == 4.5 else { return s }
            return RSASummary(run: s.run, block: RSABlock([], periodS: 60 / 4.5, originS: 0, fromS: 0, toS: 0))
        }
        let ranking = try #require(ResonanceRanking(few))
        #expect(full.entries.contains { $0.rate == 4.5 })
        #expect(!ranking.entries.contains { $0.rate == 4.5 }, "no breaths, no entry")
        #expect(ranking.entries.count == full.entries.count - 1)
    }

    @Test("an exact tie is a two-rate range, centered on the faster rate")
    func exactTie() {
        let tie = Self.run([(5, 9, 0.9, 6), (6, 9, 0.9, 6), (7, 5, 0.9, 6)], sync: 0.9)
        #expect(tie.best.rate == 6)
        #expect(tie.span == 5...6)
        #expect(tie.center.rate == 6)
    }

    @Test("a run with low pooled sync is not reliable; the clean runs are")
    func syncGate() throws {
        #expect(!Self.run0438.isReliable, "barely entrained at 7–6 /min")
        #expect(Self.run0438.best.rate == 5, "still ranked: sync gates, it does not rank")
        for clean in [Self.run1528, Self.run1647, Self.run2030] { #expect(clean.isReliable) }
        let fixture = try #require(ResonanceRanking(try Self.followed()))
        #expect(fixture.isReliable)
    }

    @Test("your rate is kept from a reliable run's center, never from a low-sync run")
    func keptResult() {
        #expect(ResonanceResult(Self.run1528, foundAtMs: 1, tzOffsetS: 0)?.rate == 5)
        #expect(ResonanceResult(Self.run0438, foundAtMs: 1, tzOffsetS: 0) == nil)
        #expect(ResonanceResult(nil, foundAtMs: 1, tzOffsetS: 0) == nil)
    }
}
