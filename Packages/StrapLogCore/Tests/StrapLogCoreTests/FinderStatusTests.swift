import Foundation
import Testing
@testable import StrapLogCore

/// What the finder tells the screens (straplog-u0h.4): estimate, settled, each run's verdict.
@Suite("FinderStatus")
struct FinderStatusTests {
    typealias R = ResonanceRankingTests

    static func candidate(_ id: Int64, _ ranking: ResonanceRanking?, sweep: Bool = true, completed: Bool = true)
        -> FinderStatus.Candidate {
        .init(recordingId: id, foundAtMs: id, tzOffsetS: 0, isSweep: sweep, completed: completed, ranking: ranking)
    }

    @Test("every run gets a verdict: counted, stopped early, unranked, low sync, or older than the newest eight")
    func verdicts() {
        let old = (1...8).map { Self.candidate(Int64($0), R.run1528) }
        let status = FinderStatus([Self.candidate(20, R.run0438), Self.candidate(19, nil), Self.candidate(18, R.run2030, completed: false),
                                   Self.candidate(17, R.run2030)] + old.reversed().map { $0 } + [Self.candidate(0, R.run1647)])
        let verdicts = Dictionary(uniqueKeysWithValues: status.runs.map { ($0.recordingId, $0.verdict) })
        #expect(verdicts[20] == .lowSync(R.run0438.sync))
        #expect(verdicts[19] == .unranked)
        #expect(verdicts[18] == .stoppedEarly)
        #expect(verdicts[17] == .counted)
        #expect(verdicts[8] == .counted && verdicts[2] == .counted)
        #expect(verdicts[1] == .superseded && verdicts[0] == .superseded, "the ninth reliable run on is out")
        #expect(status.estimate?.runs == 8)
    }

    @Test("the reasons read plainly")
    func reasons() {
        #expect(FinderStatus.Verdict.counted.reason == nil)
        #expect(FinderStatus.Verdict.lowSync(0.41).reason == "heart rate barely followed the breath (sync 41%)")
        #expect(FinderStatus.Verdict.unranked.reason == "too few breaths measured")
        #expect(FinderStatus.Verdict.stoppedEarly.reason == "stopped before the end")
        #expect(FinderStatus.Verdict.superseded.reason == "older than the newest 8 runs")
    }

    @Test("no estimate offers the sweep; an estimate offers a re-check around its rate")
    func nextScript() {
        #expect(FinderStatus.empty.nextScript == .resonance)
        let status = FinderStatus([Self.candidate(1, R.run1528)])
        #expect(status.nextScript == .recheck(around: 5))
        #expect(!status.isSettled)
    }

    @Test("a stopped run never pools, however well it ranks")
    func stoppedNeverPools() {
        #expect(FinderStatus([Self.candidate(1, R.run1528, completed: false)]).estimate == nil)
    }

    @Test("the finder's step labels are told from markers you add by hand")
    func stepLabels() {
        #expect(["training", "warmup", "follow_5.5"].allSatisfy { TrainingScript.isFinderStep(label: $0) })
        #expect(!["coffee", "end", "aborted"].contains { TrainingScript.isFinderStep(label: $0) })
        #expect(!TrainingScript.isFinderStep(label: nil))
        #expect(TrainingScript.resonance.steps.map(\.label).allSatisfy { TrainingScript.isFinderStep(label: $0) })
    }
}
