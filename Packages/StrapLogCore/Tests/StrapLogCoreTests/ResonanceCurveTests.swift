import Testing
@testable import StrapLogCore

@Suite("ResonanceCurve")
struct ResonanceCurveTests {
    typealias R = ResonanceRankingTests

    @Test("one bar per rate, slowest first, as a share of the top swing, with the range and center marked")
    func bars() throws {
        let curve = ResonanceCurve(R.run1528)
        #expect(curve.bars.map(\.rate) == [4.5, 5, 5.5, 6, 6.5, 7])
        let top = try #require(curve.bars.first { $0.rate == 5.5 })
        #expect(top.share == 1 && top.inRange && !top.isCenter, "the top is 5.5, but the range 4.5–5.5 centers on 5")
        #expect(curve.bars.first { $0.isCenter }?.rate == 5)
        #expect(curve.bars.filter(\.inRange).map(\.rate) == [4.5, 5, 5.5], "within 10% of 14.61 bpm")
        #expect(curve.bars.filter(\.isCenter).count == 1)
        let seven = try #require(curve.bars.last)
        #expect(!seven.inRange && abs(seven.share - 10.10 / 14.61) < 1e-9)
    }

    @Test("the pooled estimate draws like a run")
    func pooled() throws {
        let estimate = try #require(ResonanceEstimate(ResonanceEstimateTests.runs))
        let curve = ResonanceCurve(estimate.pooled)
        #expect(curve.bars.first { $0.isCenter }?.rate == estimate.rate)
        #expect(curve.bars.filter(\.inRange).map(\.rate).first == estimate.range.lowerBound)
    }
}
