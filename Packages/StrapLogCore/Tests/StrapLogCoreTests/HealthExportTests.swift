import Foundation
import HRVKit
import Testing
@testable import StrapLogCore

@Suite("HealthExport")
struct HealthExportTests {
    static let start: Int64 = 1_000_000

    /// A recording from `start` lasting `ms`.
    func recording(lasting ms: Int64?) -> Recording {
        var recording = Recording(name: "r", startedAtMs: Self.start, tzOffsetS: 0)
        recording.id = 1
        recording.endedAtMs = ms.map { Self.start + $0 }
        return recording
    }

    /// Beats chained from `firstOnsetMs` after the start; a nil entry is a lost beat of 1000 ms.
    func beats(_ rr1024: [Int?], firstOnsetMs: Int64 = 0) -> [Beat] {
        var t = Double(Self.start + firstOnsetMs)
        return rr1024.compactMap { rr in
            guard let rr else {
                t += 1000
                return nil
            }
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
        let export = try #require(HealthExport(recording: recording(lasting: 5000), notifications: rows, beats: []))
        #expect(export.heartRates == [HealthHeartRate(atMs: Self.start, bpm: 61),
                                      HealthHeartRate(atMs: Self.start + 2000, bpm: 63)])
    }

    @Test("a run of clean beats is its first onset, then each beat's end")
    func contiguousRun() throws {
        let export = try #require(HealthExport(recording: recording(lasting: 10_000), notifications: [],
                                               beats: beats([1024, 1024, 1024])))
        #expect(export.beats.map(\.atMs) == [0, 1000, 2000, 3000].map { Double(Self.start) + $0 })
        #expect(export.beats.map(\.precededByGap) == [true, false, false, false])
    }

    @Test("a lost beat starts a new run at the next beat's onset")
    func lostBeat() throws {
        let export = try #require(HealthExport(recording: recording(lasting: 10_000), notifications: [],
                                               beats: beats([1024, 1024, nil, 1024, 1024])))
        #expect(export.beats.map(\.atMs) == [0, 1000, 2000, 3000, 4000, 5000].map { Double(Self.start) + $0 })
        #expect(export.beats.map(\.precededByGap) == [true, false, false, true, false, false])
    }

    @Test("an artifact is left out and the beat after it is flagged")
    func artifact() throws {
        // 2048/1024 s = 2000 ms sits in the gate but is far off the rolling median.
        let rr = [1024, 1024, 1024, 2048, 1024, 1024, 1024]
        let all = beats(rr)
        #expect(RRCleaner().clean(all.map(\.rrMs)).removedIndices == [3])
        let export = try #require(HealthExport(recording: recording(lasting: 20_000), notifications: [], beats: all))
        // Ends at 1, 2, 3 s; the artifact spans 3 to 5 s; then 6, 7, 8 s.
        #expect(export.beats.map(\.atMs) == [0, 1000, 2000, 3000, 5000, 6000, 7000, 8000].map { Double(Self.start) + $0 })
        #expect(export.beats.map(\.precededByGap) == [true, false, false, false, true, false, false, false])
    }

    @Test("a first beat that began before the start contributes only its end")
    func beatAcrossStart() throws {
        let export = try #require(HealthExport(recording: recording(lasting: 10_000), notifications: [],
                                               beats: beats([1024, 1024], firstOnsetMs: -400)))
        #expect(export.beats == [HealthBeat(atMs: Double(Self.start) + 600, precededByGap: true),
                                 HealthBeat(atMs: Double(Self.start) + 1600, precededByGap: false)])
    }

    @Test("beat times strictly increase whatever the estimates do")
    func monotonic() throws {
        var all = beats([1024, 1024, 1024, 1024])
        all[2].tEndMsEst = all[1].tEndMsEst
        let export = try #require(HealthExport(recording: recording(lasting: 10_000), notifications: [], beats: all))
        #expect(zip(export.beats.dropFirst(), export.beats).allSatisfy { $0.atMs > $1.atMs })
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
}
