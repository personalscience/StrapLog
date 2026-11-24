import Foundation
import HRVKit
import StrapLogCore

/// Display strings, kept out of the views so they can be unit-tested.
enum Formats {
    /// `H:MM:SS`, or `M:SS` under an hour.
    static func elapsed(ms: Int64) -> String {
        let s = max(0, ms / 1000)
        let (h, m, sec) = (s / 3600, (s % 3600) / 60, s % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }

    /// Seconds with one decimal, e.g. `4.0 s`.
    static func gap(ms: Int64) -> String {
        String(format: "%.1f s", Double(ms) / 1000)
    }

    /// Confirms the latest marker tap, e.g. `b · 12 s ago · 5 markers`.
    static func marker(_ last: RecordingEvent?, count: Int, nowMs: Int64) -> String {
        guard let last else { return "No markers yet" }
        let ago = max(0, nowMs - last.atMs) / 1000
        return "\(last.markerText) · \(ago) s ago · \(count) marker\(count == 1 ? "" : "s")"
    }

    /// Under the chart while notifications arrive without beats (`RecorderModel.hasBeatGap`).
    static func noBeats(device: String) -> String {
        "No beats for \(RecorderModel.beatGapAfterMs / 1000) s: the \(device) may be moving or loose."
    }

    /// The armband's three temperatures, e.g. `Skin 32.9° · Band 31.5° · Body 36.5°`. The band
    /// reading is its housing, not room air (docs/SCHEMA.md, `temperature`).
    static func temperatures(_ t: TemperatureReading?) -> String {
        guard let t else { return "Temperature —" }
        func deg(_ deci: Int) -> String { String(format: "%.1f°", Double(deci) / 10) }
        return "Skin \(deg(t.skinDeci)) · Band \(deg(t.ambientDeci)) · Body \(deg(t.bodyDeci))"
    }

    /// Pulse amplitude in the sensor's raw units, and how much the arm moved in the last second,
    /// e.g. `Pulse size 320 · Movement 12 mg`.
    static func pulseAndMovement(amplitude: Int?, movementMg: Double?) -> String {
        let pulse = amplitude.map(String.init) ?? "—"
        let movement = movementMg.map { "\(Int($0.rounded())) mg" } ?? "—"
        return "Pulse size \(pulse) · Movement \(movement)"
    }

    /// A marker label as a button title: `lights_out` → `lights out`.
    static func markerButton(_ label: String) -> String {
        LiveStatus.markerTitle(label)
    }

    static func link(_ status: LinkStatus) -> String {
        switch status {
        case .searching: "Searching for \(AppBrand.current.device)…"
        case .connected(let id): "\(AppBrand.current.deviceTitle) \(id)"
        case .disconnected: "Disconnected — reconnecting"
        case .bluetoothOff: "Bluetooth is off"
        }
    }

    /// Start time in the recording's own time zone, e.g. `Oct 14, 21:05`.
    static func started(_ summary: RecordingSummary) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: summary.tzOffsetS)
        f.dateFormat = "MMM d, HH:mm"
        return f.string(from: Date(timeIntervalSince1970: Double(summary.startedAtMs) / 1000))
    }

    /// The row's second line, e.g. `Sleep · Oct 14, 21:05 · 7:58:12 · 30123 beats`.
    static func summaryLine(_ summary: RecordingSummary) -> String {
        "\(ActivityPreset.named(summary.activity).title) · \(started(summary)) · \(duration(summary)) · \(summary.beatCount) beats"
    }

    static func duration(_ summary: RecordingSummary) -> String {
        guard let end = summary.endedAtMs else { return "open" }
        return elapsed(ms: end - summary.startedAtMs)
    }

    /// A recording's length, or `open` while it has no stop.
    static func duration(ms: Int64?) -> String {
        ms.map { elapsed(ms: $0) } ?? "open"
    }

    /// Wall-clock time in a recording's own time zone, e.g. `23:41:07`, or `23:41` without seconds.
    static func clock(atMs: Int64, tzOffsetS: Int, seconds: Bool = true) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: tzOffsetS)
        f.dateFormat = seconds ? "HH:mm:ss" : "HH:mm"
        return f.string(from: Date(timeIntervalSince1970: Double(atMs) / 1000))
    }

    /// Whole minutes, as hours and minutes from an hour up: `45 min`, `7 h 05 min`.
    static func minutes(_ minutes: Double) -> String {
        let m = Int(minutes.rounded())
        return m < 60 ? "\(m) min" : String(format: "%d h %02d min", m / 60, m % 60)
    }

    /// Where Files shows an export: the iCloud container's Documents is iCloud Drive → <app>;
    /// the local fallback is Documents/<app>.
    static func exportLocation(_ url: URL, app: String = AppBrand.current.appName) -> String {
        url.path.contains("/Mobile Documents/")
            ? "Files → iCloud Drive → \(app) → \(url.lastPathComponent)"
            : "Files → On My iPhone → \(app) → \(app)/\(url.lastPathComponent)"
    }

    // MARK: Overnight

    /// How an overnight recording will end, e.g. `5 min resting at 06:30, then stops; or after 10 min upright`.
    static func overnightPlan(_ plan: OvernightPlan, uprightStopMs: Int64 = OvernightPlan.defaultUprightStopMs,
                              timeZone: TimeZone = .current) -> String {
        let upright = "\(uprightStopMs / 60_000) min upright"
        guard let wake = plan.wakeAtMs else { return "Stops after \(upright)" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = timeZone
        f.dateFormat = "HH:mm"
        let wakeTime = f.string(from: Date(timeIntervalSince1970: Double(wake) / 1000))
        return "\(OvernightPlan.restingMs / 60_000) min resting at \(wakeTime), then stops; or after \(upright)"
    }

    // MARK: Live metrics

    /// Two decimals (α1, LnRMSSD), or `--`.
    static func decimal(_ v: Double?) -> String {
        v.map { String(format: "%.2f", $0) } ?? "--"
    }

    /// `42.1 ms`, or `--`.
    static func ms(_ v: Double?) -> String {
        v.map { String(format: "%.1f ms", $0) } ?? "--"
    }

    /// `61 bpm`, or `--`.
    static func bpm(_ v: Double?) -> String {
        v.map { String(format: "%.0f bpm", $0) } ?? "--"
    }

    /// Breaths per minute as `12.6/min`, or `--`.
    static func breaths(_ rate: BreathRate?) -> String {
        rate.map { String(format: "%.1f/min", $0.perMinute) } ?? "--"
    }

    /// Minutes the breathing rate was read from, of those with motion: `10 of 17 min`, or nil.
    static func breathMinutes(_ rate: BreathRate?) -> String? {
        rate.map { "\($0.windows) of \($0.ofWindows) min" }
    }

    /// A fraction as `1.2 %`, or `--`.
    static func percent(_ fraction: Double?) -> String {
        fraction.map { String(format: "%.1f %%", $0 * 100) } ?? "--"
    }

    /// Seconds since, switching to minutes past a minute: `12 s ago`, `3 min ago`.
    static func ago(ms: Int64) -> String {
        let s = max(0, ms) / 1000
        return s < 60 ? "\(s) s ago" : "\(s / 60) min ago"
    }

    /// The line under the hero tiles: latest window's RMSSD and artifacts, and how old α1 is.
    static func heroSubline(rmssd: Double?, artifactRate: Double?, alpha1AtMs: Int64?, nowMs: Int64) -> String {
        guard let alpha1AtMs else { return "First α1 after 2 min of beats" }
        return "RMSSD \(ms(rmssd)) · artifacts \(percent(artifactRate)) · α1 \(ago(ms: nowMs - alpha1AtMs))"
    }

    /// The HR tile's overnight lines: lowest 2-min HR so far and when (the window's centre, in
    /// the recording's time zone), then whole minutes recorded, e.g. `Low 46 at 03:40` / `5 h 12 min`.
    static func overnightLow(lowest: TrendPoint?, tzOffsetS: Int, elapsedMs: Int64) -> String {
        let low = lowest.map { String(format: "Low %.0f at ", $0.value) + clock(atMs: $0.atMs, tzOffsetS: tzOffsetS, seconds: false) }
        return "\(low ?? "Low --")\n\(minutes(Double(max(0, elapsedMs) / 60_000)))"
    }

    /// Toolbar title while recording, e.g. `12:41 · RAVINE`.
    static func recordingTitle(name: String, elapsedMs: Int64) -> String {
        name.isEmpty ? elapsed(ms: elapsedMs) : "\(elapsed(ms: elapsedMs)) · \(name)"
    }

    /// `82 %`, or `--`.
    static func battery(_ percent: Int?) -> String {
        percent.map { "\($0) %" } ?? "--"
    }

    /// Strap battery at start and end, e.g. `82 % → 79 %`; one value when unchanged.
    static func batteryRange(start: Int?, end: Int?) -> String {
        start == end ? battery(start) : "\(battery(start)) → \(battery(end))"
    }

    /// Under the device details: what to check while nothing is linked.
    static func strapHint(_ status: LinkStatus) -> String? {
        switch status {
        case .connected: nil
        case .bluetoothOff: "Turn Bluetooth on in Control Center."
        case .searching, .disconnected: AppBrand.current.wearHint
        }
    }

    /// Under the switch-device button.
    static func switchStrapFooter(recording: Bool, brand: AppBrand = .current) -> String {
        recording
            ? "Stop recording to switch \(brand.device)s."
            : "\(brand.appName) forgets this \(brand.device) and connects to the next one it finds. Take the old \(brand.device) off first."
    }

    /// Under Record's heart rate: the link in a few words, with the battery once known,
    /// e.g. `Strap connected · 82 %`.
    static func strapStatus(_ status: LinkStatus, battery: Int?, brand: AppBrand = .current) -> String {
        switch status {
        case .connected:
            "\(brand.deviceTitle) connected" + (battery.map { " · \(Self.battery($0))" } ?? "")
        case .searching: "Searching for \(brand.device)…"
        case .disconnected: "\(brand.deviceTitle) lost, reconnecting"
        case .bluetoothOff: "Bluetooth is off"
        }
    }

    /// A Recordings section header, e.g. `November 2026`.
    static func recordingMonth(_ month: RecordingMonth) -> String {
        let names = DateFormatter().standaloneMonthSymbols ?? []
        let name = names.indices.contains(month.month - 1) ? names[month.month - 1] : "\(month.month)"
        return "\(name) \(month.year)"
    }

    /// Settings, under the Apple Health switch: whether writing is allowed and what still waits.
    static func healthStatus(on: Bool, access: HealthAccess?, pending: Int) -> String? {
        switch access {
        case .denied: return "Not allowed. Open the Health app, then Sharing → Apps, to let \(AppBrand.current.appName) write."
        case .allowed where on:
            return pending == 0 ? "Allowed. Each recording is saved when it stops."
                : "Allowed. \(pending) recording\(pending == 1 ? "" : "s") waiting to be saved."
        case .allowed, .notAsked, nil: return nil
        }
    }

    static func deviceId(_ status: LinkStatus) -> String {
        if case .connected(let id) = status { id } else { "--" }
    }

    static func text(_ value: String?) -> String {
        value ?? "--"
    }

    // MARK: Chart

    static func span(_ span: ChartSpan) -> String {
        switch span {
        case .all: "All"
        case .hour: "1 h"
        default: "\(span.rawValue) min"
        }
    }

    static func metric(_ metric: ChartMetric) -> String {
        switch metric {
        case .heartRate: "HR"
        case .alpha1: "α1"
        case .rr: "RR"
        }
    }

    /// Shown over the chart until it has two points to draw.
    static func chartEmpty(_ metric: ChartMetric) -> String {
        metric == .alpha1 ? "α1 after 2 min of beats" : "Waiting for beats…"
    }

    static func axis(_ metric: ChartMetric) -> String {
        switch metric {
        case .heartRate: "bpm"
        case .alpha1: "DFA α1"
        case .rr: "RR ms"
        }
    }

    static func contact(_ contact: Bool) -> String {
        contact ? "Skin contact" : "No skin contact"
    }

    // MARK: Pacer

    static func rate(_ breathsPerMinute: Double) -> String {
        String(format: "%.1f breaths / min", breathsPerMinute)
    }

    /// Whole seconds left in this half-breath, rounded up so it never shows 0 while running.
    static func countdown(seconds: Double) -> String {
        String(Int(seconds.rounded(.up)))
    }

    // MARK: Training

    /// A script on its Start button, e.g. `calibration · 19 min`.
    static func trainingScript(_ script: TrainingScript) -> String {
        "\(script.name) · \(Int((Double(script.totalMs) / 60_000).rounded())) min"
    }

    /// The step in progress, e.g. `follow_6 · 6.0/min · 1:23 left`, or `Starting…` between steps.
    static func trainingStep(_ step: TrainingStep?, secondsLeft: Int?) -> String {
        guard let step else { return "Starting…" }
        let rate = step.pacerRate.map { String(format: " · %.1f/min", $0) } ?? ""
        let left = secondsLeft.map { " · \(elapsed(ms: Int64($0) * 1000)) left" } ?? ""
        return step.label + rate + left
    }

    /// A Training run's step on the session screen, e.g. `5.5/min · 1:23 left`, or the step's
    /// label for an unpaced one (`hold_1 · 0:20 left`).
    static func trainingSessionLine(_ step: TrainingStep?, secondsLeft: Int?) -> String {
        guard let step else { return "Starting…" }
        let what = step.pacerRate.map { String(format: "%.1f/min", $0) } ?? step.label
        return what + (secondsLeft.map { " · \(elapsed(ms: Int64($0) * 1000)) left" } ?? "")
    }

    // MARK: Heart follows breath (RSA)

    /// The fitted 4-breath swing, e.g. `8.6 bpm`; a dash before the first fit.
    static func rsaSwing(_ fit: CosinorFit?) -> String {
        fit.map { String(format: "%.1f bpm", $0.swing) } ?? "— bpm"
    }

    /// Sync as a percentage, e.g. `88%`; a dash before the first fit.
    static func rsaSync(_ fit: CosinorFit?) -> String {
        fit.map { "\(Int((max(0, $0.sync) * 100).rounded()))%" } ?? "—"
    }

    /// Where HR peaks against the pacer's turn from in to out, e.g.
    /// `HR peaks 1.0 s into the out-breath` or `HR peaks 0.5 s before the out-breath`.
    static func rsaPeak(_ fit: CosinorFit, pacer: BreathingPacer) -> String {
        rsaPeak(fraction: fit.peakFraction, inhaleFraction: pacer.ratio.inhaleFraction, periodMs: pacer.periodMs)
    }

    /// `rsaPeak` for a peak `fraction` of a breath of `periodMs` whose in-breath is `inhaleFraction` of it.
    static func rsaPeak(fraction: Double, inhaleFraction: Double, periodMs: Double) -> String {
        "HR peaks " + fromTurn(fraction: fraction, inhaleFraction: inhaleFraction, periodMs: periodMs)
    }

    /// The session screen's peak line: `rsaPeak` with its verdict in words, e.g.
    /// `HR peaks 0.9 s before the out-breath · close` (straplog-b1i).
    static func rsaPeakLine(_ fit: CosinorFit, pacer: BreathingPacer) -> String {
        rsaPeak(fit, pacer: pacer) + " · " + RSAJudgement(fit).word
    }

    /// Where the peak line's target sits for this pace and ratio, e.g.
    /// `Aim: 0.7 s into the out-breath` at 5/min 1:1. The target is a fixed share of the breath
    /// from inhale start (`RSADefaults.peakTargetFraction`), so it moves against the turn with the ratio.
    static func rsaPeakAim(_ pacer: BreathingPacer) -> String {
        "Aim: " + fromTurn(fraction: RSADefaults.peakTargetFraction, inhaleFraction: pacer.ratio.inhaleFraction,
                           periodMs: pacer.periodMs)
    }

    /// The per-breath bars' label, e.g. `Swing per breath · full bar 12 bpm`.
    static func rsaBarsCaption(topBpm: Double) -> String {
        String(format: "Swing per breath · full bar %.0f bpm", topBpm)
    }

    /// Under the heart-rate trace: what the line and the shading are.
    static let rsaTraceLegend = "Heart rate, last minute · shaded: pacer breath · lines: teal in, indigo out"

    /// A point `fraction` into a breath against the turn from in to out, e.g.
    /// `1.0 s into the out-breath` or `0.5 s before the out-breath`.
    private static func fromTurn(fraction: Double, inhaleFraction: Double, periodMs: Double) -> String {
        var d = fraction - inhaleFraction
        d -= d.rounded()   // to [-0.5, 0.5] of a breath from the turn
        let seconds = String(format: "%.1f s", abs(d) * periodMs / 1000)
        return d >= 0 ? "\(seconds) into the out-breath" : "\(seconds) before the out-breath"
    }

    /// A pacer run on the recording detail screen, e.g. `6.0/min · 3:00`.
    static func rsaRunTitle(_ summary: RSASummary) -> String {
        "\(summary.run.stamp.rateText) · \(elapsed(ms: summary.run.stopMs - summary.run.startMs))"
    }

    /// Its results, e.g. `swing 8.2 bpm · sync 88% · 15/15 breaths`, or `no fit · 3/3 breaths`
    /// when the run is under `RSADefaults.windowBreaths` whole breaths.
    static func rsaRunResult(_ summary: RSASummary) -> String {
        let b = summary.block
        let breaths = "\(b.validBreaths)/\(b.breaths.count) breaths"
        guard let swing = b.swing, let sync = b.sync else { return "no fit · \(breaths)" }
        return String(format: "swing %.1f bpm · sync %d%% · ", swing, Int((max(0, sync) * 100).rounded())) + breaths
    }

    /// Where HR peaked across the run, as `rsaPeak` words; nil with no fit.
    static func rsaRunPeak(_ summary: RSASummary) -> String? {
        summary.block.peakFraction.map {
            rsaPeak(fraction: $0, inhaleFraction: summary.run.stamp.inhaleFraction,
                    periodMs: summary.run.periodMs)
        }
    }

    /// The resonance finder's answer as the range of rates near the top swing (straplog-9fr.15),
    /// e.g. `Largest swing at 4.5–5.5/min`, or `Largest swing at 6.5/min` for one rate.
    static func resonanceBest(_ ranking: ResonanceRanking) -> String {
        let span = ranking.span
        return span.lowerBound == span.upperBound
            ? String(format: "Largest swing at %.1f/min", span.lowerBound)
            : String(format: "Largest swing at %.1f–%.1f/min", span.lowerBound, span.upperBound)
    }

    /// Why a low-sync run is not kept as your rate (straplog-9fr.14); nil for a reliable run.
    static func resonanceWarning(_ ranking: ResonanceRanking) -> String? {
        guard !ranking.isReliable else { return nil }
        return "Low sync (\(percent(ranking.sync))): heart rate barely followed the breath, "
            + "so this run is not kept as your rate."
    }

    /// Your resonance rate on the pacer screen, e.g. `Your rate: 5.5/min · found Nov 15`.
    static func resonanceRate(_ result: ResonanceResult) -> String {
        String(format: "Your rate: %.1f/min · found ", result.rate) + shortDate(ms: result.foundAtMs, tzOffsetS: result.tzOffsetS)
    }

    /// A day as it read where it was recorded, e.g. `Nov 15`.
    private static func shortDate(ms: Int64, tzOffsetS: Int) -> String {
        var style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        style.timeZone = TimeZone(secondsFromGMT: tzOffsetS) ?? .current
        return Date(timeIntervalSince1970: Double(ms) / 1000).formatted(style)
    }

    /// The result block's line under the estimate, by what the finder suggests next.
    static func finderAdvice(_ prompt: TrainingRunner.FinderPrompt) -> String {
        switch prompt {
        case .find:
            "Find your rate: the resonance finder paces you from 6.5 down to 4.5 breaths a minute and tells you where your heart rate swings most."
        case .recheck:
            "A re-check of three rates around it narrows it down. Run it a few more times and the app will tell you when the rate has settled."
        case .settled:
            "Settled: your last three runs left the rate where it was. A re-check now and then keeps it current."
        }
    }

    /// One finder run in the list, e.g. `Nov 15 · sweep · counted`, or
    /// `Nov 14 · re-check · not counted: too few breaths measured`.
    static func finderRun(_ run: FinderStatus.Run) -> String {
        let kind = run.isSweep ? "sweep" : "re-check"
        let verdict = run.verdict.reason.map { "not counted: \($0)" } ?? "counted"
        return "\(shortDate(ms: run.foundAtMs, tzOffsetS: run.tzOffsetS)) · \(kind) · \(verdict)"
    }

    /// A bar's rate label, e.g. `5.5`.
    static func finderBarRate(_ bar: ResonanceCurve.Bar) -> String { String(format: "%g", bar.rate) }

    /// The button that sets the pacer to the finder's answer, e.g. `Use 5.5/min for the pacer`,
    /// or `Pacer set to 5.5/min` once it is.
    static func resonanceUse(_ rate: Double, inUse: Bool) -> String {
        String(format: inUse ? "Pacer set to %.1f/min" : "Use %.1f/min for the pacer", rate)
    }

    /// One ranked rate with the windows behind it (straplog-9fr.16),
    /// e.g. `5.5/min · swing 12.3 bpm · sync 88% · 6 fits`.
    static func resonanceEntry(_ entry: ResonanceRanking.Entry) -> String {
        String(format: "%.1f/min · swing %.1f bpm · sync ", entry.rate, entry.swing)
            + percent(entry.sync) + " · \(entry.windows) " + (entry.windows == 1 ? "fit" : "fits")
    }

    /// A 0–1 sync as a whole percentage, negatives as 0%.
    private static func percent(_ sync: Double) -> String { "\(Int((max(0, sync) * 100).rounded()))%" }

    /// The panel's status line while it has no fit yet; nil once it has one.
    static func rsaWaiting(_ reading: RSAReading?, connected: Bool, device: String) -> String? {
        guard let reading else {
            return connected ? "Waiting for heartbeats…" : "Needs the \(device) connected"
        }
        guard reading.fit == nil else { return nil }
        return reading.warmingUp ? "Follow the pacer: the trace fills as you breathe"
            : "Swing and sync after \(RSADefaults.windowBreaths) full breaths"
    }
}
