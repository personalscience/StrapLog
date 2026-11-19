import Testing
@testable import StrapLogCore

@Suite("FollowVerdict")
struct FollowVerdictTests {
    @Test("the four cases, split at the thresholds; nothing until both are measured")
    func cases() {
        #expect(FollowVerdict(breath: 0.78, heart: 0.89) == .together)
        #expect(FollowVerdict(breath: 0.78, heart: 0.45) == .heartLags)
        #expect(FollowVerdict(breath: 0.05, heart: 0.2) == .offPacer)
        #expect(FollowVerdict(breath: 0.08, heart: 0.7) == .breathUnread)
        #expect(FollowVerdict(breath: FollowVerdict.breathMin, heart: FollowVerdict.heartMin) == .together)
        #expect(FollowVerdict(breath: nil, heart: 0.9) == nil)
        #expect(FollowVerdict(breath: 0.9, heart: nil) == nil)
    }

    @Test("the thresholds sit between the 261115 replay's followed and wrong-rate readings")
    func thresholds() {
        // Arm live stream: followed 0.54–0.80, wrong rate −0.02–0.08. Heart: followed 0.6–0.9.
        #expect(0.08 < FollowVerdict.breathMin && FollowVerdict.breathMin < 0.54)
        #expect(FollowVerdict.heartMin == ResonanceRanking.minSync)
    }
}
