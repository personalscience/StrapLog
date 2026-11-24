import Foundation

/// One calendar month of the Recordings list, in each recording's own local time
/// (`tz_offset_s`), so a night recorded abroad files under the month it was there.
public struct RecordingMonth: Sendable, Equatable, Identifiable {
    public let year: Int
    public let month: Int
    public let recordings: [RecordingSummary]

    public var id: Int { year * 100 + month }

    public init(year: Int, month: Int, recordings: [RecordingSummary]) {
        self.year = year
        self.month = month
        self.recordings = recordings
    }

    /// Groups `recordings` by month, keeping their order within and across months, so
    /// newest-first in gives newest month first out.
    public static func grouping(_ recordings: [RecordingSummary]) -> [RecordingMonth] {
        var months: [RecordingMonth] = []
        for recording in recordings {
            let (year, month) = yearMonth(recording)
            if let last = months.last, last.year == year, last.month == month {
                months[months.count - 1] = RecordingMonth(year: year, month: month, recordings: last.recordings + [recording])
            } else {
                months.append(RecordingMonth(year: year, month: month, recordings: [recording]))
            }
        }
        return months
    }

    private static func yearMonth(_ recording: RecordingSummary) -> (Int, Int) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: recording.tzOffsetS) ?? .gmt
        let date = Date(timeIntervalSince1970: Double(recording.startedAtMs) / 1000)
        let parts = calendar.dateComponents([.year, .month], from: date)
        return (parts.year ?? 0, parts.month ?? 0)
    }
}
