import Foundation
import Testing
@testable import StrapLogCore

@Suite("RecordingMonth")
struct RecordingMonthTests {
    /// 2026-11-01 00:30 UTC.
    static let novemberFirstMs: Int64 = 1_793_493_000_000

    func summary(_ id: Int64, atMs: Int64, tz: Int = 0) -> RecordingSummary {
        RecordingSummary(id: id, name: "R\(id)", startedAtMs: atMs, endedAtMs: nil, tzOffsetS: tz, beatCount: 0)
    }

    @Test("groups by month, keeping the order given")
    func groups() {
        let day: Int64 = 86_400_000
        let list = [summary(3, atMs: Self.novemberFirstMs + 2 * day), summary(2, atMs: Self.novemberFirstMs),
                    summary(1, atMs: Self.novemberFirstMs - 2 * day)]
        let months = RecordingMonth.grouping(list)
        #expect(months.map(\.id) == [202_611, 202_610])
        #expect(months.map { $0.recordings.map(\.id) } == [[3, 2], [1]])
    }

    @Test("a recording files under the month it was in where it was made")
    func localTime() {
        // 00:30 UTC on 1 November is still 31 October in Seattle (UTC-7).
        let months = RecordingMonth.grouping([summary(1, atMs: Self.novemberFirstMs, tz: -7 * 3600)])
        #expect(months.map(\.id) == [202_610])
    }

    @Test("no recordings, no months")
    func empty() {
        #expect(RecordingMonth.grouping([]).isEmpty)
    }
}
