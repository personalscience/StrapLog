import Foundation
import HRVKit
import StrapLogCore
import Testing
@testable import StrapLog

@Suite("Formats")
struct FormatsTests {
    @Test("elapsed: M:SS under an hour, H:MM:SS above, never negative")
    func elapsed() {
        #expect(Formats.elapsed(ms: 0) == "0:00")
        #expect(Formats.elapsed(ms: 61_999) == "1:01")
        #expect(Formats.elapsed(ms: 3_600_000 + 5_000) == "1:00:05")
        #expect(Formats.elapsed(ms: -5_000) == "0:00")
    }

    @Test("no-beats line names the device and the 10 s threshold")
    func noBeats() {
        #expect(Formats.noBeats(device: "armband") == "No beats for 10 s: the armband may be moving or loose.")
    }

    @Test("armband temperatures and pulse/movement line, with dashes before data")
    func optical() {
        #expect(Formats.temperatures(TemperatureReading(ambientDeci: 315, skinDeci: 329, bodyDeci: 365))
                == "Skin 32.9° · Band 31.5° · Body 36.5°")
        #expect(Formats.temperatures(nil) == "Temperature —")
        #expect(Formats.pulseAndMovement(amplitude: 320, movementMg: 11.6) == "Pulse size 320 · Movement 12 mg")
        #expect(Formats.pulseAndMovement(amplitude: nil, movementMg: nil) == "Pulse size — · Movement —")
    }

    @Test("gap in seconds with one decimal")
    func gap() {
        #expect(Formats.gap(ms: 4_000) == "4.0 s")
        #expect(Formats.gap(ms: 12_340) == "12.3 s")
    }

    @Test("overnight plan line: wake time in local time, then the upright rule")
    func overnightPlan() {
        let pdt = TimeZone(secondsFromGMT: -7 * 3600)!
        #expect(Formats.overnightPlan(OvernightPlan(wakeAtMs: 1_760_621_400_000), timeZone: pdt)
                == "5 min resting at 06:30, then stops; or after 10 min upright")
        #expect(Formats.overnightPlan(OvernightPlan(wakeAtMs: nil)) == "Stops after 10 min upright")
    }

    @Test("start time uses the recording's own time zone")
    func started() {
        // 2025-10-09T08:53:20Z at UTC−7 → Oct 9, 01:53
        let s = RecordingSummary(id: 1, name: "x", startedAtMs: 1_760_000_000_000, endedAtMs: 1_760_000_600_000,
                                 tzOffsetS: -7 * 3600, beatCount: 3)
        #expect(Formats.started(s) == "Oct 9, 01:53")
        #expect(Formats.duration(s) == "10:00")
    }

    @Test("overnight line: lowest HR and whole minutes recorded")
    func overnightLow() {
        // 2026-10-24 10:40:30 UTC is 03:40 in Pacific daylight time (UTC-7).
        let low = TrendPoint(atMs: 1_792_838_430_000, value: 46.4)
        #expect(Formats.overnightLow(lowest: low, tzOffsetS: -25_200, elapsedMs: 18_779_000) == "Low 46 at 03:40\n5 h 12 min")
        #expect(Formats.overnightLow(lowest: nil, tzOffsetS: 0, elapsedMs: 179_999) == "Low --\n2 min")
    }

    @Test("summary strings: duration or open, clock in the recording's zone, minutes as h/min")
    func summaryStrings() {
        #expect(Formats.duration(ms: 28_812_000) == "8:00:12")
        #expect(Formats.duration(ms: nil) == "open")
        #expect(Formats.clock(atMs: 1_760_000_000_000, tzOffsetS: -7 * 3600) == "01:53:20")
        #expect(Formats.minutes(44.6) == "45 min")
        #expect(Formats.minutes(425) == "7 h 05 min")
        #expect(Formats.batteryRange(start: 82, end: 79) == "82 % → 79 %")
        #expect(Formats.batteryRange(start: 82, end: 82) == "82 %")
        #expect(Formats.batteryRange(start: nil, end: nil) == "--")
    }

    @Test("open recordings show 'open'")
    func open() {
        let s = RecordingSummary(id: 1, name: "x", startedAtMs: 0, endedAtMs: nil, tzOffsetS: 0, beatCount: 0)
        #expect(Formats.duration(s) == "open")
    }

    @Test("marker confirmation: note, seconds since, count")
    func marker() {
        #expect(Formats.marker(nil, count: 0, nowMs: 0) == "No markers yet")
        let e = RecordingEvent(recordingId: 1, atMs: 10_000, kind: .marker, note: "b")
        #expect(Formats.marker(e, count: 1, nowMs: 10_400) == "b · 0 s ago · 1 marker")
        #expect(Formats.marker(e, count: 5, nowMs: 22_000) == "b · 12 s ago · 5 markers")
        let labelled = RecordingEvent(recordingId: 1, atMs: 10_000, kind: .marker, label: "awake", note: "bathroom")
        #expect(Formats.marker(labelled, count: 2, nowMs: 10_000) == "awake · bathroom · 0 s ago · 2 markers")
        #expect(Formats.markerButton("lights_out") == "lights out")
    }

    @Test("live metric values, with -- when a window has none")
    func liveMetrics() {
        #expect(Formats.decimal(0.8234) == "0.82")
        #expect(Formats.decimal(nil) == "--")
        #expect(Formats.ms(42.06) == "42.1 ms")
        #expect(Formats.bpm(61.4) == "61 bpm")
        #expect(Formats.percent(0.0123) == "1.2 %")
        #expect(Formats.percent(nil) == "--")
        #expect(Formats.contact(false) == "No skin contact")
    }

    @Test("hero subline and freshness")
    func heroSubline() {
        #expect(Formats.ago(ms: 12_500) == "12 s ago")
        #expect(Formats.ago(ms: 185_000) == "3 min ago")
        #expect(Formats.ago(ms: -1) == "0 s ago")
        #expect(Formats.heroSubline(rmssd: 8.12, artifactRate: 0.004, alpha1AtMs: nil, nowMs: 0)
                == "First α1 after 2 min of beats")
        #expect(Formats.heroSubline(rmssd: 8.12, artifactRate: 0.004, alpha1AtMs: 10_000, nowMs: 22_000)
                == "RMSSD 8.1 ms · artifacts 0.4 % · α1 12 s ago")
        #expect(Formats.heroSubline(rmssd: nil, artifactRate: nil, alpha1AtMs: 0, nowMs: 0)
                == "RMSSD -- · artifacts -- · α1 0 s ago")
    }

    @Test("toolbar title and device fields")
    func device() {
        #expect(Formats.recordingTitle(name: "RAVINE", elapsedMs: 761_000) == "12:41 · RAVINE")
        #expect(Formats.recordingTitle(name: "", elapsedMs: 5_000) == "0:05")
        #expect(Formats.battery(82) == "82 %")
        #expect(Formats.battery(nil) == "--")
        #expect(Formats.deviceId(.connected(deviceId: "A1B2C3D4")) == "A1B2C3D4")
        #expect(Formats.deviceId(.searching) == "--")
        #expect(Formats.text(nil) == "--")
    }

    @Test("chart span chip and tab labels")
    func chart() {
        #expect(ChartSpan.allCases.map(Formats.span) == ["1 min", "2 min", "5 min", "15 min", "30 min", "1 h", "All"])
        #expect(ChartMetric.allCases.map(Formats.metric) == ["HR", "α1", "RR"])
        #expect(Formats.axis(.rr) == "RR ms")
    }

    @Test("pacer rate and countdown")
    func pacer() {
        #expect(Formats.rate(4.5) == "4.5 breaths / min")
        #expect(Formats.countdown(seconds: 5) == "5")
        #expect(Formats.countdown(seconds: 0.2) == "1")
    }


    @Test("export location names the Files path for iCloud and the local fallback")
    func exportLocation() {
        let cloud = URL(fileURLWithPath: "/private/var/mobile/Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents/x.sqlite")
        let local = URL(fileURLWithPath: "/var/mobile/Containers/Data/Application/ID/Documents/StrapLog/x.sqlite")
        #expect(Formats.exportLocation(cloud) == "Files → iCloud Drive → StrapLog → x.sqlite")
        #expect(Formats.exportLocation(local) == "Files → On My iPhone → StrapLog → StrapLog/x.sqlite")
    }

    @Test("the strap hint shows only while unlinked; switching is refused while recording")
    func strapHints() {
        #expect(Formats.strapHint(.connected(deviceId: "A")) == nil)
        #expect(Formats.strapHint(.searching)?.contains("wet electrodes") == true)
        #expect(Formats.strapHint(.bluetoothOff)?.contains("Bluetooth") == true)
        #expect(Formats.switchStrapFooter(recording: true) == "Stop recording to switch straps.")
    }

    @Test("training: script length in whole minutes; step with rate and time left")
    func training() {
        #expect(Formats.trainingScript(.calibration) == "calibration · 19 min")
        #expect(Formats.trainingScript(.rehearsal) == "rehearsal · 2 min")
        let follow = TrainingStep.paced("follow_6", say: "", rate: 6, seconds: 180)
        #expect(Formats.trainingStep(follow, secondsLeft: 83) == "follow_6 · 6.0/min · 1:23 left")
        #expect(Formats.trainingStep(.quiet("hold_1", say: "", seconds: 30), secondsLeft: 20) == "hold_1 · 0:20 left")
        #expect(Formats.trainingStep(nil, secondsLeft: nil) == "Starting…")
        #expect(Formats.trainingSessionLine(follow, secondsLeft: 83) == "6.0/min · 1:23 left")
        #expect(Formats.trainingSessionLine(.quiet("hold_1", say: "", seconds: 30), secondsLeft: 20) == "hold_1 · 0:20 left")
    }

    @Test("RSA: swing and sync with dashes before a fit; peak against the turn to out")
    func rsa() {
        let fit = CosinorFit(mean: 60, slope: 0, swing: 8.56, sync: 0.876, peakFraction: 0.6, n: 40)
        #expect(Formats.rsaSwing(fit) == "8.6 bpm")
        #expect(Formats.rsaSwing(nil) == "— bpm")
        #expect(Formats.rsaSync(fit) == "88%")
        #expect(Formats.rsaSync(nil) == "—")
        let six = BreathingPacer(breathsPerMinute: 6, startedAtMs: 0)
        #expect(Formats.rsaPeak(fit, pacer: six) == "HR peaks 1.0 s into the out-breath")
        let early = CosinorFit(mean: 60, slope: 0, swing: 8, sync: 0.8, peakFraction: 0.45, n: 40)
        #expect(Formats.rsaPeak(early, pacer: six) == "HR peaks 0.5 s before the out-breath")
        let wrapped = CosinorFit(mean: 60, slope: 0, swing: 8, sync: 0.8, peakFraction: 0.05, n: 40)
        #expect(Formats.rsaPeak(wrapped, pacer: six) == "HR peaks 4.5 s before the out-breath")
        let fourSix = BreathingPacer(breathsPerMinute: 6, ratio: .fourSix, startedAtMs: 0)
        #expect(Formats.rsaPeak(fit, pacer: fourSix) == "HR peaks 2.0 s into the out-breath")
    }

    @Test("RSA on the session screen: peak line with its verdict, the aim per pace and ratio, bar label (straplog-b1i)")
    func rsaSessionScreen() {
        let five = BreathingPacer(breathsPerMinute: 5, startedAtMs: 0)
        // Rik's 2026-11-19 screenshot: 0.9 s before the turn at 5/min 1:1 is 0.425 of the breath, amber.
        let early = CosinorFit(mean: 60, slope: 0, swing: 11.3, sync: 0.78, peakFraction: 0.425, n: 40)
        #expect(Formats.rsaPeakLine(early, pacer: five) == "HR peaks 0.9 s before the out-breath · close")
        #expect(Formats.rsaPeakAim(five) == "Aim: 0.7 s into the out-breath")
        let six = BreathingPacer(breathsPerMinute: 6, startedAtMs: 0)
        #expect(Formats.rsaPeakAim(six) == "Aim: 0.6 s into the out-breath")
        #expect(Formats.rsaPeakAim(BreathingPacer(breathsPerMinute: 6, ratio: .fourSix, startedAtMs: 0))
                == "Aim: 1.6 s into the out-breath")
        #expect(Formats.rsaPeakAim(BreathingPacer(breathsPerMinute: 6, ratio: .oneTwo, startedAtMs: 0))
                == "Aim: 2.3 s into the out-breath")
        let onTarget = CosinorFit(mean: 60, slope: 0, swing: 10, sync: 0.8, peakFraction: 0.56, n: 40)
        #expect(Formats.rsaPeakLine(onTarget, pacer: six).hasSuffix(" · on target"))
        #expect(Formats.rsaBarsCaption(topBpm: 12) == "Swing per breath · full bar 12 bpm")
    }

    @Test("RSA per pacer run: rate and length, results, and the peak")
    func rsaRun() throws {
        // 6/min for 70 s from t=0; HR 60 ± 5 peaking 0.6 into each breath.
        var tEnd: [Int64] = [], rr: [Double] = [], t = 0.0
        while t < 80 {
            let wave = { (at: Double) in 60 + 5 * cos(2 * .pi * (at / 10 - 0.6)) }
            let hr = wave(t + 30 / wave(t))   // the rate at the beat's midpoint, where InstantHR puts it
            t += 60 / hr
            tEnd.append(Int64((t * 1000).rounded()))
            rr.append(60_000 / hr)
        }
        let run = PacerRun(stamp: try #require(PacerStamp(note: "6.0/min in5.0 out5.0 t0=0")), startMs: 0, stopMs: 70_000)
        let s = try #require(RSASummary.of([run], tEndMs: tEnd, rrMs: rr).first)
        #expect(Formats.rsaRunTitle(s) == "6.0/min · 1:10")
        #expect(Formats.rsaRunResult(s) == "swing 10.0 bpm · sync 100% · 5/5 breaths")   // 2 settling breaths skipped
        #expect(Formats.rsaRunPeak(s) == "HR peaks 1.0 s into the out-breath")
        let short = PacerRun(stamp: run.stamp, startMs: 0, stopMs: 40_000)
        let few = try #require(RSASummary.of([short], tEndMs: tEnd, rrMs: rr).first)
        #expect(Formats.rsaRunResult(few) == "no fit · 2/2 breaths")
        #expect(Formats.rsaRunPeak(few) == nil)
    }

    @Test("RSA waiting line: before beats, warming up, before the first fit, then none")
    func rsaWaiting() {
        #expect(Formats.rsaWaiting(nil, connected: false, device: "H10") == "Needs the H10 connected")
        #expect(Formats.rsaWaiting(nil, connected: true, device: "H10") == "Waiting for heartbeats…")
        let warming = RSAReading(atMs: 0, trace: [], breaths: [], fit: nil, warmingUp: true)
        #expect(Formats.rsaWaiting(warming, connected: true, device: "H10") == "Follow the pacer: the trace fills as you breathe")
        let warm = RSAReading(atMs: 0, trace: [], breaths: [], fit: nil, warmingUp: false)
        #expect(Formats.rsaWaiting(warm, connected: true, device: "H10") == "Swing and sync after 4 full breaths")
        let fit = CosinorFit(mean: 60, slope: 0, swing: 8, sync: 0.8, peakFraction: 0.6, n: 40)
        #expect(Formats.rsaWaiting(RSAReading(atMs: 0, trace: [], breaths: [], fit: fit, warmingUp: false),
                                   connected: true, device: "H10") == nil)
    }

    @Test("resonance: the range near the top swing, a warning for low sync, fits per rate")
    func resonance() {
        let e = ResonanceRanking.Entry.init
        let range = ResonanceRanking(entries: [e(5.5, 14.61, 0.67, 6), e(4.5, 13.92, 0.76, 4), e(7, 10.1, 0.87, 1)],
                                     sync: 0.87)
        #expect(Formats.resonanceBest(range) == "Largest swing at 4.5–5.5/min")
        #expect(Formats.resonanceWarning(range) == nil)
        #expect(Formats.resonanceEntry(range.entries[0]) == "5.5/min · swing 14.6 bpm · sync 67% · 6 fits")
        #expect(Formats.resonanceEntry(range.entries[2]) == "7.0/min · swing 10.1 bpm · sync 87% · 1 fit")
        let low = ResonanceRanking(entries: [e(5, 11.05, 0.70, 5), e(6, 5.45, 0.38, 7)], sync: 0.41)
        #expect(Formats.resonanceBest(low) == "Largest swing at 5.0/min")
        #expect(Formats.resonanceWarning(low)
                == "Low sync (41%): heart rate barely followed the breath, so this run is not kept as your rate.")
    }

    @Test("your resonance rate, dated where it was found")
    func resonanceRate() {
        // 2025-11-15 09:46 UTC: still the 15th in Seattle, already the 16th at UTC+15.
        let pacific = ResonanceResult(rate: 5.5, foundAtMs: 1_763_200_000_000, tzOffsetS: -28_800)
        #expect(Formats.resonanceRate(pacific) == "Your rate: 5.5/min · found Nov 15")
        let east = ResonanceResult(rate: 6, foundAtMs: 1_763_200_000_000, tzOffsetS: 54_000)
        #expect(Formats.resonanceRate(east) == "Your rate: 6.0/min · found Nov 16")
    }

    @Test("a finder run in the list: when, which protocol, and whether it counted and why not")
    func finderRun() {
        let counted = FinderStatus.Run(recordingId: 1, foundAtMs: 1_763_200_000_000, tzOffsetS: -28_800, isSweep: true, verdict: .counted)
        #expect(Formats.finderRun(counted) == "Nov 15 · sweep · counted")
        let dropped = FinderStatus.Run(recordingId: 2, foundAtMs: 1_763_200_000_000, tzOffsetS: -28_800, isSweep: false,
                                       verdict: .lowSync(0.41))
        #expect(Formats.finderRun(dropped) == "Nov 15 · re-check · not counted: heart rate barely followed the breath (sync 41%)")
        #expect(Formats.finderBarRate(.init(rate: 5.5, share: 1, inRange: true, isCenter: true)) == "5.5")
    }

    @Test("Record's status line: the link in a few words, with the battery once known")
    func strapStatus() {
        #expect(Formats.strapStatus(.connected(deviceId: "A"), battery: 82) == "Strap connected · 82 %")
        #expect(Formats.strapStatus(.connected(deviceId: "A"), battery: nil) == "Strap connected")
        #expect(Formats.strapStatus(.searching, battery: 82) == "Searching for strap…")
        #expect(Formats.strapStatus(.bluetoothOff, battery: nil) == "Bluetooth is off")
    }

    @Test("a Recordings section header names its month")
    func recordingMonth() {
        #expect(Formats.recordingMonth(RecordingMonth(year: 2026, month: 11, recordings: [])) == "November 2026")
    }

    @Test("Apple Health status: silent until asked, then allowed with what waits, or how to allow it")
    func healthStatus() {
        #expect(Formats.healthStatus(on: false, access: nil, pending: 0) == nil)
        #expect(Formats.healthStatus(on: false, access: .notAsked, pending: 0) == nil)
        #expect(Formats.healthStatus(on: false, access: .allowed, pending: 0) == nil)
        #expect(Formats.healthStatus(on: true, access: .allowed, pending: 0)?.hasPrefix("Allowed.") == true)
        #expect(Formats.healthStatus(on: true, access: .allowed, pending: 1)?.contains("1 recording waiting") == true)
        #expect(Formats.healthStatus(on: true, access: .allowed, pending: 2)?.contains("2 recordings waiting") == true)
        #expect(Formats.healthStatus(on: false, access: .denied, pending: 0)?.contains("Health app") == true)
    }
}
