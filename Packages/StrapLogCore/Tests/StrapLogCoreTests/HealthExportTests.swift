import Foundation
import HRVKit
import Testing
@testable import StrapLogCore

@Suite("HealthExport")
struct HealthExportTests {
    static let start: Int64 = 1_000_000

    /// A recording from `start` lasting `ms`.
    func recording(lasting ms: Int64?, activity: ActivityPreset = .sleep) -> Recording {
        var recording = Recording(name: "r", activity: activity.id, startedAtMs: Self.start, tzOffsetS: 0)
        recording.id = 1
        recording.endedAtMs = ms.map { Self.start + $0 }
        return recording
    }

    /// Beats chained from the start.
    func beats(_ rr1024: [Int]) -> [Beat] {
        var t = Double(Self.start)
        return rr1024.map { rr in
            t += BeatTiming.ms(fromRR1024: rr)
            return Beat(recordingId: 1, notificationId: 1, idx: 0, rr1024: rr, tEndMsEst: Int64(t.rounded()))
        }
    }

    @Test("an open recording has no export")
    func openRecording() {
        #expect(HealthExport(recording: recording(lasting: nil), notifications: [], beats: []) == nil)
    }

    @Test("the key depends only on the start, so a rename keeps it")
    func key() {
        var renamed = recording(lasting: 1000)
        renamed.name = "other"
        #expect(HealthExport.key(for: renamed) == HealthExport.key(for: recording(lasting: 1000)))
        #expect(HealthExport.key(for: renamed) == "straplog-recording-1000000")
    }

    @Test("heart rates are the notifications inside the recording with a reading, one per instant")
    func heartRates() throws {
        let rows = [(-5, 60), (0, 61), (1000, 0), (2000, 63), (2000, 70), (9000, 64)].map {
            HeartNotification(recordingId: 1, receivedAtMs: Self.start + Int64($0.0), hrBpm: $0.1, contact: true, nRR: 0)
        }
        let export = try #require(HealthExport(recording: recording(lasting: 5000, activity: .other),
                                               notifications: rows, beats: []))
        #expect(export.heartRates == [HealthHeartRate(atMs: Self.start, bpm: 61),
                                      HealthHeartRate(atMs: Self.start + 2000, bpm: 63)])
    }

    @Test("SDNN comes per 5-minute window, with a shorter last window of at least a minute")
    func windows() throws {
        // 7 minutes of alternating 1000 and 1100 ms beats.
        let rr = (0..<400).map { $0.isMultiple(of: 2) ? 1024 : 1126 }
        let all = beats(rr)
        let lasting = all.last!.tEndMsEst - Self.start
        #expect(lasting > 400_000 && lasting < 450_000)
        let export = try #require(HealthExport(recording: recording(lasting: lasting), notifications: [], beats: all))
        #expect(export.sdnn.map(\.startMs) == [Self.start, Self.start + 300_000])
        #expect(export.sdnn.map(\.endMs) == [Self.start + 300_000, Self.start + lasting])
        let first = all.filter { $0.tEndMsEst < Self.start + 300_000 }.map(\.rrMs)
        #expect(export.sdnn[0].sdnnMs == TimeDomain.sdnn(first))
        #expect(abs(export.sdnn[0].sdnnMs - 50) < 1)
    }

    @Test("a tail under a minute and a window mostly without beats get no SDNN")
    func skippedWindows() throws {
        // 5.5 minutes: one full window, then a 30 s tail.
        let full = beats(Array(repeating: 1024, count: 330))
        let export = try #require(HealthExport(recording: recording(lasting: 330_000), notifications: [], beats: full))
        #expect(export.sdnn.map(\.startMs) == [Self.start])

        // 100 s of beats in a 5-minute recording: a third of the window.
        let sparse = beats(Array(repeating: 1024, count: 100))
        let thin = try #require(HealthExport(recording: recording(lasting: 300_000), notifications: [], beats: sparse))
        #expect(thin.sdnn.isEmpty)
    }

    @Test("a two-minute recording gets one SDNN over its whole length")
    func shortRecording() throws {
        let all = beats(Array(repeating: 1024, count: 120))
        let export = try #require(HealthExport(recording: recording(lasting: 120_000), notifications: [], beats: all))
        #expect(export.sdnn == [HealthSDNN(startMs: Self.start, endMs: Self.start + 120_000, sdnnMs: 0)])
    }

    @Test("only a sleep recording gets SDNN", arguments: [ActivityPreset.breathing, .other])
    func sleepOnly(activity: ActivityPreset) throws {
        let all = beats(Array(repeating: 1024, count: 330))
        let export = try #require(HealthExport(recording: recording(lasting: 330_000, activity: activity),
                                               notifications: [], beats: all))
        #expect(export.sdnn.isEmpty)
    }
}
