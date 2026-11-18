import Testing
@testable import StrapLogCore

/// The finder's answer pooled across runs (straplog-u0h.2).
@Suite("ResonanceEstimate")
struct ResonanceEstimateTests {
    typealias R = ResonanceRankingTests

    static func run(_ ranking: ResonanceRanking, at ms: Int64) -> ResonanceEstimate.Run {
        .init(ranking: ranking, foundAtMs: ms, tzOffsetS: -28_800)
    }

    /// Rik's runs, newest first (261117-0438 was barely entrained and does not count).
    static let runs = [run(R.run0438, at: 4), run(R.run2030, at: 3), run(R.run1647, at: 2), run(R.run1528, at: 1)]

    @Test("three reliable runs pool to 5–6 /min, centered on 5.5, though their own winners were 5.5, 5 and 6.5")
    func pools() throws {
        let e = try #require(ResonanceEstimate(Self.runs))
        #expect(e.runs == 3, "the low-sync run is out")
        #expect(e.range == 5...6)
        #expect(e.rate == 5.5)
        #expect(e.foundAtMs == 3, "the newest run that counted")
        #expect(e.pooled.best.swing == e.pooled.entries.map(\.swing).max())
        let share = try #require(e.pooled.entries.first { $0.rate == 5.5 }).swing
        #expect(abs(share - 0.974) < 0.001, "median of 1, 0.974 and 0.719 of each run's top")
    }

    @Test("a run's size does not matter: scaling one run's swings changes nothing")
    func normalised() throws {
        let big = ResonanceRanking(entries: R.run1647.entries.map { .init(rate: $0.rate, swing: $0.swing * 10,
                                                                          sync: $0.sync, windows: $0.windows) },
                                   sync: R.run1647.sync)
        let a = try #require(ResonanceEstimate(Self.runs))
        let b = try #require(ResonanceEstimate([Self.run(R.run2030, at: 3), Self.run(big, at: 2), Self.run(R.run1528, at: 1)]))
        #expect(a.pooled.entries.map(\.swing).map { ($0 * 1000).rounded() }
                == b.pooled.entries.map(\.swing).map { ($0 * 1000).rounded() })
    }

    @Test("only the newest eight reliable runs count")
    func newestEight() throws {
        let old = (0..<8).map { Self.run(R.run1528, at: Int64($0)) }
        let e = try #require(ResonanceEstimate([Self.run(R.run2030, at: 100)] + old + [Self.run(R.run1647, at: -1)]))
        #expect(e.runs == ResonanceEstimate.maxRuns)
        #expect(e.foundAtMs == 100)
    }

    @Test("nothing reliable, no runs, or a single rate pooled: no estimate")
    func nothing() {
        #expect(ResonanceEstimate([]) == nil)
        #expect(ResonanceEstimate([Self.run(R.run0438, at: 1)]) == nil)
    }

    @Test("a rate one run lacks is pooled over the runs that measured it")
    func missingRate() throws {
        let short = ResonanceRanking(entries: R.run1528.entries.filter { $0.rate != 4.5 }, sync: R.run1528.sync)
        let e = try #require(ResonanceEstimate([Self.run(short, at: 2), Self.run(R.run1647, at: 1)]))
        #expect(e.pooled.entries.count == 6)
        #expect(e.pooled.entries.first { $0.rate == 4.5 }?.windows == 4, "only 1647 measured it")
    }

    @Test("the kept result is the estimate's rate and latest run")
    func result() throws {
        let e = try #require(ResonanceEstimate(Self.runs))
        #expect(ResonanceResult(e) == ResonanceResult(rate: 5.5, foundAtMs: 3, tzOffsetS: -28_800))
    }

    /// A reliable run whose swing falls off 3 bpm per /min from `peak`.
    static func peaked(at peak: Double, at ms: Int64, sweep: Bool = true) -> ResonanceEstimate.Run {
        let entries = [4.5, 5, 5.5, 6, 6.5].map {
            ResonanceRanking.Entry(rate: $0, swing: 12 - 3 * abs($0 - peak), sync: 0.8, windows: 5)
        }
        return .init(ranking: ResonanceRanking(entries: entries, sync: 0.8), foundAtMs: ms, tzOffsetS: -28_800, isSweep: sweep)
    }

    @Test("settled once the last three runs left the pooled rate where it was; not before, and not while it moves")
    func settled() {
        let steady = (0..<4).map { Self.peaked(at: 5.5, at: Int64(10 - $0)) }
        #expect(ResonanceEstimate.isSettled(steady))
        #expect(!ResonanceEstimate.isSettled(Array(steady.prefix(3))), "three runs are not enough: the first set the rate")
        let moving = [Self.peaked(at: 6.5, at: 4), Self.peaked(at: 6.5, at: 3), Self.peaked(at: 6.5, at: 2),
                      Self.peaked(at: 5, at: 1)]
        #expect(!ResonanceEstimate.isSettled(moving))
        #expect(!ResonanceEstimate.isSettled(steady.map { _ in Self.run(R.run0438, at: 1) }), "low-sync runs do not count")
    }

    @Test("re-checks alone never settle: a sweep must be among the four runs")
    func settledNeedsSweep() {
        let rechecks = (0..<4).map { Self.peaked(at: 5.5, at: Int64(10 - $0), sweep: false) }
        #expect(!ResonanceEstimate.isSettled(rechecks))
        #expect(ResonanceEstimate.isSettled(Array(rechecks.prefix(3)) + [Self.peaked(at: 5.5, at: 1)]))
        #expect(!ResonanceEstimate.isSettled([Self.peaked(at: 5.5, at: 9, sweep: false), rechecks[1], rechecks[2], rechecks[3],
                                              Self.peaked(at: 5.5, at: 1)]), "a sweep older than the four does not count")
    }

    @Test("the estimate on one line: rate, range, runs")
    func summary() throws {
        #expect(try #require(ResonanceEstimate(Self.runs)).summary == "5.5 /min (5.0–6.0) · 3 runs")
        let one = try #require(ResonanceEstimate([Self.run(R.run1528, at: 1)]))
        #expect(one.summary == "5.0 /min (4.5–5.5) · 1 run")
    }
}
