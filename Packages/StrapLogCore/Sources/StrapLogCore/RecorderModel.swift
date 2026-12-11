import Foundation
import GRDB
import Observation
import OSLog

/// The app's view model: forwards sensor events to the `RecordingSession` and keeps the
/// state the screens display. User actions never throw; failures land in `errorMessage`.
@MainActor
@Observable
public final class RecorderModel {
    public private(set) var link = LinkStatus.searching
    public private(set) var battery: Int?
    /// From the strap's Device Information Service; kept across disconnects.
    public private(set) var firmware: String?
    public private(set) var serialNumber: String?
    public private(set) var heartRate: Int?
    public private(set) var contact: Bool?
    /// The sensor's latest temperature report; nil until one arrives (never, for the H10).
    public private(set) var temperature: TemperatureReading?
    /// The last seconds of raw PPG and its pulse amplitude, from a sensor that streams it.
    public private(set) var ppg = PpgTrace()
    /// How much the sensor moved in the last whole second: spread of |a| in mg (as
    /// `motion.rms_mg`); nil before the first second completes.
    public private(set) var movementMg: Double?
    /// Reduces live accelerometer batches to seconds for `movementMg`; never saved.
    private var movement = MotionReducer(recordingId: 0)
    /// The recording being written, or nil when idle.
    public private(set) var activeRecording: Recording?
    public private(set) var beatCount = 0
    /// Receive time of the latest HR notification while recording.
    public private(set) var lastHeardAtMs: Int64?
    /// Receive time of the latest notification that carried RR intervals while recording.
    public private(set) var lastBeatAtMs: Int64?
    /// Longest silence between HR notifications in the active recording.
    public private(set) var longestGapMs: Int64 = 0
    /// Markers of the active recording, oldest first.
    public private(set) var markers: [RecordingEvent] = []
    /// Latest marker in the active recording, so the UI can confirm a tap.
    public var lastMarker: RecordingEvent? { markers.last }
    public var markerCount: Int { markers.count }
    /// HRV windows and RR history for the active recording.
    public private(set) var live = LiveMetrics()
    /// The running breathing pacer, or nil. It runs with or without a recording; only a
    /// recording's `pacer_start`/`pacer_stop` events are saved.
    public private(set) var pacer: BreathingPacer?
    /// Whether the full-screen breathing session is up (`showPacerScreen`); the ECG, breath and
    /// RSA streams run only while it is (straplog-ffr.2).
    public private(set) var pacerScreenShown = false
    /// Whether the pacer's switches are up as a sheet over the session (`showPacerOptions`).
    public private(set) var pacerOptionsShown = false
    /// The selected tab. The tab bar sets it; starting a recording brings Record forward.
    public var tab = AppTab.record
    /// Whether the pacer screen shows the live ECG and pulses on its beats (`setECG`), remembered
    /// in `PacerSettings.ecgKey`. The strap streams ECG only while that screen is on screen.
    public private(set) var ecgOn: Bool
    /// What the connected source can stream; set when `consume` starts.
    public private(set) var capabilities = SensorCapabilities()
    /// Whether the pacer screen shows ECG: asked for, and the sensor has it.
    public var ecgShown: Bool { capabilities.ecg && ecgOn }
    /// The last few seconds of live ECG, while it streams; empty otherwise.
    public private(set) var ecg = EcgTrace()
    /// Whether the pacer screen shows the breath measured by the strap's accelerometer against
    /// the pacer (`setBreath`), remembered in `PacerSettings.breathKey`.
    public private(set) var breathOn: Bool
    /// The measured breath while the pacer screen shows it; nil otherwise.
    public private(set) var breath: BreathReading?
    /// Whether the pacer screen shows heart rate following the breath (`setRSA`), remembered
    /// in `PacerSettings.rsaKey`.
    public private(set) var rsaOn: Bool
    /// Whether the pacer screen shows RSA: asked for, and the sensor's RR is beat-accurate.
    public var rsaShown: Bool { capabilities.beatToBeat && rsaOn }
    /// Heart rate against the pacer's breath while the pacer screen shows it; nil otherwise.
    /// Fed with or without a recording; never written to the database.
    public private(set) var rsa: RSAReading?
    /// The pacer setup's rate (`setPacerRate`), remembered in `PacerSettings.rateKey`.
    public private(set) var pacerRate: Double
    /// The pacer setup's inhale:exhale ratio (`setPacerRatio`), remembered in `PacerSettings.ratioKey`.
    public private(set) var pacerRatio: BreathRatio
    /// Whether the pacer plays its tones (`setPacerSound`), remembered in `PacerSettings.soundKey`,
    /// where `PacerSounds` reads it at each cue.
    public private(set) var pacerSound: Bool
    /// Your resonance rate (`recordResonance`, `useResonance`), remembered in
    /// `PacerSettings.resonanceKey`.
    public private(set) var resonance: ResonanceResult?
    /// The finder's pooled estimate, whether it has settled, and every recent run's verdict;
    /// replayed from the recordings, so reloaded (`adoptFinderEstimate`) when they change.
    public private(set) var finder = FinderStatus.empty
    public private(set) var recordings: [RecordingSummary] = []
    public private(set) var lastSnapshot: URL?
    /// The recording that just stopped, for Home's summary card; cleared by the next Start.
    public private(set) var lastFinished: RecordingDetail?
    /// An export the user asked to share as they stopped (`StopChoice.share`); the app shows
    /// the share sheet while it is set and calls `shareHandled()` when that closes.
    public private(set) var shareRequest: URL?
    public private(set) var errorMessage: String?
    /// Whether finished recordings are written to Apple Health (`setHealth`), remembered in
    /// `HealthPreferences.enabledKey`. Always false in an app without a `HealthSink`.
    public private(set) var healthOn: Bool
    /// Whether this app can write to Apple Health at all.
    public var healthAvailable: Bool { health != nil }
    /// What Apple Health allows, as of the last `refreshHealthStatus`; nil before the first.
    public private(set) var healthAccess: HealthAccess?
    /// Kept recordings still waiting to be written to Apple Health.
    public private(set) var healthPendingCount = 0
    /// The user's marker bars, one per activity.
    public private(set) var markerPresets: MarkerPresets
    /// Free-text marker notes offered as suggestions, most recent first.
    public private(set) var recentNotes: [RecentNote] = []

    public var isRecording: Bool { activeRecording != nil }

    /// What the Live Activity shows: the recording, or between recordings the strap's HR
    /// (`LiveStatus.idle`) once a strap has linked; nil before that.
    public var liveStatus: LiveStatus? {
        let strapId: String? = if case .connected(let deviceId) = link { deviceId } else { nil }
        guard let rec = activeRecording else {
            guard strapSeen else { return nil }
            return .idle(heartRate: heartRate, contact: contact, linked: strapId != nil, battery: battery, strapId: strapId)
        }
        return LiveStatus(name: rec.name, activity: rec.activity, startedAtMs: rec.startedAtMs, heartRate: heartRate,
                          contact: contact, linked: strapId != nil, alpha1: live.latest?.alpha1, rmssd: live.latest?.rmssd,
                          battery: battery, markers: activePreset.markers, markerCount: markerCount,
                          lastMarkerLabel: lastMarker?.label, lastMarkerText: lastMarker?.markerText,
                          lastMarkerAtMs: lastMarker?.atMs, beatGap: hasBeatGap, strapId: strapId)
    }

    /// Notifications keep arriving but none has carried a beat for `beatGapAfterMs`: the strap
    /// is linked but not reading. Checked as notifications arrive (there is no timer); a strap
    /// that goes fully quiet shows as unlinked or stale instead.
    public var hasBeatGap: Bool {
        guard let lastBeatAtMs, let lastHeardAtMs else { return false }
        return lastHeardAtMs - lastBeatAtMs >= Self.beatGapAfterMs
    }
    /// The active recording's preset: its marker bar. `other` when idle.
    public var activePreset: ActivityPreset { markerPresets.preset(activeRecording?.activity ?? ActivityPreset.other.id) }

    private let session: RecordingSession
    private let database: StrapLogDatabase
    private let exports: ExportFolder
    private let snapshotEveryMs: Int64
    private let clock: any WallClock
    private let display: (any LiveStatusDisplay)?
    private let health: (any HealthSink)?
    private var throttle: LiveStatusThrottle
    /// Where `markerPresets` is saved.
    private let defaults: UserDefaults
    /// The source being consumed; told to stream motion only while recording.
    private var source: (any HeartSource)?
    /// Plays the pacer's turns while it runs, or nil with nothing to play them on.
    private let pacerClock: PacerClock?
    /// Whether a strap has linked since launch (or since `forgetStrap`): the idle status exists.
    private var strapSeen = false
    /// Whether the app is on screen; the ECG never streams in the background.
    private var inForeground = true
    /// The live ECG's log line every 30 s, while it streams.
    @ObservationIgnored private var ecgTally = EcgTally()
    private static let ecgLog = Logger(subsystem: Bundle.main.bundleIdentifier ?? "StrapLogCore", category: "ecg")
    private static let healthLog = Logger(subsystem: Bundle.main.bundleIdentifier ?? "StrapLogCore", category: "health")
    /// Kept recordings not yet written to Apple Health.
    private let healthPending: HealthPending
    /// Follows the breath against the running pacer while `breathWanted`.
    private var breathTracker: BreathTracker?
    /// Follows HR against the running pacer while `rsaWanted`.
    private var rsaTracker: RSATracker?

    /// Default `snapshotEveryMs`: a crash or a dead phone mid-night loses at most 30 min of export.
    public static let defaultSnapshotEveryMs: Int64 = 30 * 60_000
    /// Going to the background exports a snapshot only if the last one (or the start) is at
    /// least this old (straplog-n7f.6: each background relaunch exported again).
    public static let backgroundSnapshotAfterMs: Int64 = 5 * 60_000
    /// How long notifications may arrive without beats before `LiveStatus.beatGap` is set.
    public static let beatGapAfterMs: Int64 = 10_000
    /// How many `recentNotes` to offer.
    public static let recentNoteLimit = 100

    /// `appVersion` is stamped into every export (`ExportMeta`, `index.json`).
    public init(database: StrapLogDatabase, exports: ExportFolder, clock: any WallClock = SystemClock(),
                snapshotEveryMs: Int64 = RecorderModel.defaultSnapshotEveryMs, appVersion: String = "dev",
                defaults: UserDefaults = .standard, display: (any LiveStatusDisplay)? = nil,
                throttle: LiveStatusThrottle = LiveStatusThrottle(), cues: (any PacerCueSink)? = nil,
                sleeper: any PacerSleeper = TaskSleeper(), health: (any HealthSink)? = nil) {
        self.database = database
        self.clock = clock
        self.display = display
        self.health = health
        self.healthOn = health != nil && defaults.bool(forKey: HealthPreferences.enabledKey)
        self.healthPending = HealthPending(defaults: defaults)
        self.throttle = throttle
        self.exports = exports
        self.snapshotEveryMs = snapshotEveryMs
        self.defaults = defaults
        self.pacerClock = cues.map { PacerClock(clock: clock, sleeper: sleeper, sink: $0) }
        let markerPresets = MarkerPresets.load(from: defaults)
        self.markerPresets = markerPresets
        self.ecgOn = defaults.bool(forKey: PacerSettings.ecgKey)
        self.breathOn = defaults.bool(forKey: PacerSettings.breathKey)
        self.rsaOn = defaults.bool(forKey: PacerSettings.rsaKey)
        self.pacerRate = PacerSettings.rate(in: defaults)
        self.pacerRatio = PacerSettings.ratio(defaults.string(forKey: PacerSettings.ratioKey))
        self.pacerSound = defaults.bool(forKey: PacerSettings.soundKey)
        self.resonance = ResonanceResult.load(from: defaults)
        self.session = RecordingSession(database: database, clock: clock, appVersion: appVersion,
                                        markerPresets: markerPresets)
    }

    /// Call once at launch, before `consume`: reattaches to an unfinished recording.
    public func launch() async {
        await perform {
            if let id = try await session.resumeIfOpen() { try loadActive(id) }
            try refreshRecordings()
            try refreshRecentNotes()
            try await adoptFinderResultIfNone()
        }
        publishStatus()
    }

    /// Feeds `source` into the session until it finishes. Runs for the app's lifetime.
    public func consume(_ source: some HeartSource) async {
        self.source = source
        capabilities = source.capabilities
        await session.use(capabilities)
        updateStreams()
        for await event in source.events() {
            // Display only, a couple of times a second: nothing to record, snapshot or stop for.
            if case .ecg = event.payload {
                apply(event)
                continue
            }
            var beats: [TimedBeat] = []
            await perform {
                beats = try await session.ingest(event)
                guard case .heartRate = event.payload,
                      let url = try await session.snapshotIfDue(into: exports.url(), everyMs: snapshotEveryMs)
                else { return }
                lastSnapshot = url
            }
            apply(event, beats: beats)
            await perform {
                if let resting = try await session.beginRestingIfDue() { markers.append(resting) }
            }
            if let reason = await session.autoStopDue() {
                await finish(because: reason)
                await sendToHealth(lastFinished)
            }
            publishStatus()
        }
    }

    /// An empty or blank `name` becomes `activity.defaultName`. `plan` applies to `overnight` activities.
    /// `rawMotion` keeps every accelerometer sample (`acc`), for training runs.
    public func start(_ activity: ActivityPreset = .other, name: String,
                      plan: OvernightPlan = OvernightPlan(wakeAtMs: nil), rawMotion: Bool = false) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        await perform {
            let id = try await session.start(activity, name: trimmed, plan: plan, rawMotion: rawMotion)
            lastFinished = nil
            try loadActive(id)
            tab = .record
            updateBreathTracking()
            if let pacer { try await session.logPacerStart(pacer) }
            try refreshRecordings()
        }
        publishStatus()
    }

    /// Stops the recording and exports it; `.share` then asks for the share sheet, and
    /// `.discard` deletes it again (rows and export), leaving no `lastFinished`. A kept
    /// recording also goes to Apple Health if `healthOn`.
    public func stop(_ choice: StopChoice = .save) async {
        await finish(because: nil)
        guard let finished = lastFinished else { return }
        switch choice {
        case .save:
            await sendToHealth(finished)
        case .share:
            shareRequest = lastSnapshot
            await sendToHealth(finished)
        case .discard:
            lastFinished = nil
            await delete(id: finished.id)
        }
    }

    public func shareHandled() {
        shareRequest = nil
    }

    /// Forgets the current strap so the next one found becomes the user's strap. Refused while
    /// recording: dropping the link mid-recording would cut the recording short.
    public func forgetStrap() {
        guard !isRecording else { return }
        source?.forgetDevice()
        link = .searching
        strapSeen = false
        heartRate = nil
        contact = nil
        temperature = nil
        battery = nil
        firmware = nil
        serialNumber = nil
        publishStatus()
    }

    /// The active recording's plan, nil unless it is overnight.
    public var overnightPlan: OvernightPlan? {
        guard let rec = activeRecording, activePreset.overnight else { return nil }
        return OvernightPlan(contextJSON: rec.context)
    }

    /// A label from `activePreset.markers`, free text, or both; blank text is dropped.
    public func marker(label: String? = nil, note: String? = nil) async {
        await addMarker(label: label, note: note, atMs: nil)
    }

    /// Starts a note now, so its marker keeps this moment however long the typing takes.
    public func beginNote() -> NoteDraft {
        NoteDraft(startedAtMs: clock.nowMs())
    }

    /// Adds `draft`'s note, dated when it began; never before the recording it lands in.
    public func marker(note: String, draft: NoteDraft) async {
        let atMs = activeRecording.map { max(draft.startedAtMs, $0.startedAtMs) }
        await addMarker(label: nil, note: note, atMs: atMs)
    }

    /// `recentNotes` to offer for `query` (`RecentNote.suggestions`), for the active recording.
    public func noteSuggestions(matching query: String) -> [String] {
        RecentNote.suggestions(recentNotes, matching: query, activity: activeRecording?.activity ?? "")
    }

    private func addMarker(label: String?, note: String?, atMs: Int64?) async {
        let note = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = note?.isEmpty == false ? note : nil
        guard label != nil || text != nil else { return }
        await perform {
            let marker = try await session.marker(label: label, note: text, atMs: atMs)
            // In time order: a marker sent from the Watch can land while a note is being typed.
            let index = markers.lastIndex { $0.atMs <= marker.atMs }.map { $0 + 1 } ?? 0
            markers.insert(marker, at: index)
            if text != nil { try refreshRecentNotes() }
        }
        publishStatus()
    }

    /// Replaces `activity`'s marker bar (`MarkerPresets.setMarkers`); takes effect at once,
    /// in the active recording too.
    public func setMarkers(_ labels: [String], for activity: ActivityPreset) async {
        var edited = markerPresets
        edited.setMarkers(labels, for: activity.id)
        await save(edited)
    }

    /// Restores `activity`'s built-in marker bar.
    public func resetMarkers(for activity: ActivityPreset) async {
        var edited = markerPresets
        edited.reset(activity.id)
        await save(edited)
    }

    /// Starts the pacer at `breathsPerMinute` (within `BreathingPacer.rates`) and `ratio`, replacing a running one.
    public func startPacer(breathsPerMinute: Double, ratio: BreathRatio = .default) async {
        await stopPacer()
        let started = BreathingPacer(breathsPerMinute: breathsPerMinute, ratio: ratio, startedAtMs: clock.nowMs())
        pacer = started
        pacerClock?.run(started)
        updateBreathTracking()
        updateRSATracking()
        guard isRecording else { return }
        await perform { try await session.logPacerStart(started) }
    }

    public func stopPacer() async {
        guard pacer != nil else { return }
        pacer = nil
        pacerClock?.stop()
        updateBreathTracking()
        updateRSATracking()
        guard isRecording else { return }
        await perform { try await session.logPacerStop() }
    }

    /// Shows or hides the breathing session screen. A running pacer keeps running (and cueing)
    /// behind Home or Recording; only `stopPacer` stops it.
    public func showPacerScreen(_ shown: Bool) {
        pacerScreenShown = shown
        updateStreams()
    }

    /// Shows or hides the pacer's switches over the session screen.
    public func showPacerOptions(_ shown: Bool) {
        pacerOptionsShown = shown
    }

    /// Starts the pacer at the setup's rate and ratio and opens the session screen over it.
    public func startPacerSession() async {
        await startPacer(breathsPerMinute: pacerRate, ratio: pacerRatio)
        showPacerScreen(true)
    }

    /// Stops the pacer and closes the session screen, back to the tab beneath.
    public func endPacerSession() async {
        await stopPacer()
        showPacerOptions(false)
        showPacerScreen(false)
    }

    /// The session screen's wind button: leaves it for the tab beneath, the pacer still running.
    public func leavePacerSession() {
        showPacerOptions(false)
        showPacerScreen(false)
    }

    /// Turns the pacer screen's live ECG and beat pulse on or off, and remembers it.
    public func setECG(_ on: Bool) {
        ecgOn = on
        defaults.set(on, forKey: PacerSettings.ecgKey)
        updateECGStreaming()
    }

    /// Turning the Apple Health export on asks for write access first; it stays off if that
    /// fails. Call in the foreground.
    public func setHealth(_ on: Bool) async {
        guard let health else { return }
        if on {
            do { try await health.authorize() } catch {
                errorMessage = Self.healthMessage(error)
                await refreshHealthStatus()
                return
            }
        }
        healthOn = on
        defaults.set(on, forKey: HealthPreferences.enabledKey)
        await refreshHealthStatus()
    }

    /// Reads what Apple Health allows and how many recordings wait, for Settings.
    public func refreshHealthStatus() async {
        guard let health else { return }
        healthAccess = await health.access()
        healthPendingCount = healthPending.ids.count
    }

    /// Turns the pacer screen's measured breath on or off, and remembers it.
    public func setBreath(_ on: Bool) {
        breathOn = on
        defaults.set(on, forKey: PacerSettings.breathKey)
        updateBreathTracking()
    }

    /// Turns the pacer screen's heart-rate-follows-breath panel on or off, and remembers it.
    public func setRSA(_ on: Bool) {
        rsaOn = on
        defaults.set(on, forKey: PacerSettings.rsaKey)
        updateRSATracking()
    }

    /// Sets the pacer setup's rate, snapped to what `BreathingPacer` takes, and remembers it.
    public func setPacerRate(_ rate: Double) {
        pacerRate = PacerSettings.rate(rate)
        defaults.set(pacerRate, forKey: PacerSettings.rateKey)
    }

    /// Sets the pacer setup's inhale:exhale ratio, and remembers it.
    public func setPacerRatio(_ ratio: BreathRatio) {
        pacerRatio = ratio
        defaults.set(ratio.rawValue, forKey: PacerSettings.ratioKey)
    }

    /// Turns the pacer's tones on or off, and remembers it.
    public func setPacerSound(_ on: Bool) {
        pacerSound = on
        defaults.set(on, forKey: PacerSettings.soundKey)
    }

    /// Remembers `result` as your resonance rate, leaving the pacer's rate alone.
    public func recordResonance(_ result: ResonanceResult) {
        resonance = result
        result.save(to: defaults)
    }

    /// Reloads `finder`; with no resonance rate kept, takes the pooled estimate's rate.
    private func adoptFinderResultIfNone() async throws {
        try await reloadFinder()
        guard resonance == nil, let estimate = finder.estimate else { return }
        recordResonance(ResonanceResult(estimate))
    }

    private func reloadFinder() async throws {
        finder = try await database.writer.read { try FinderStatus.load(db: $0) }
    }

    /// Reloads `finder` and keeps the rate of its estimate pooled over every finder recording,
    /// replacing any kept one (a finder run just finished); the rate is left alone when no
    /// finder run ranks reliably.
    public func adoptFinderEstimate() async throws {
        try await reloadFinder()
        guard let estimate = finder.estimate else { return }
        recordResonance(ResonanceResult(estimate))
    }

    /// Makes `result` your resonance rate and the pacer's rate ('Use X/min').
    public func useResonance(_ result: ResonanceResult) {
        recordResonance(result)
        setPacerRate(result.rate)
    }

    /// Scene phase changes. Going to the background while recording also exports a snapshot,
    /// since the app may not come back to the foreground before it is killed, unless one is
    /// under `backgroundSnapshotAfterMs` old: a background relaunch then exports nothing new.
    /// Coming to the foreground also imports snapshots missing from the database.
    public func appPhase(_ phase: AppPhase) async {
        inForeground = phase == .foreground
        updateStreams()
        await perform {
            try await session.appPhase(phase)
            guard phase == .background, isRecording,
                  let url = try await session.snapshotIfDue(into: exports.url(), everyMs: Self.backgroundSnapshotAfterMs)
            else { return }
            lastSnapshot = url
        }
        if phase == .foreground {
            await importSnapshots()
            await sendPendingToHealth()
        }
    }

    /// Imports snapshots from the export folders that the database lacks (after a reinstall,
    /// say), then refreshes the list and every folder's index. Evicted iCloud files are
    /// requested and import on a later call.
    public func importSnapshots() async {
        await perform {
            let folders = await exports.all()
            let exports = self.exports
            let imported = try await session.importSnapshots(from: folders) { exports.requestDownload($0) }
            guard !imported.isEmpty else { return }
            for directory in folders { try await session.reindex(directory) }
            try refreshRecordings()
            try refreshRecentNotes()
            try await adoptFinderResultIfNone()
        }
    }

    /// Deletes a finished recording and its snapshot file from every export folder, and
    /// drops it from each folder's `index.json`.
    public func delete(_ summary: RecordingSummary) async {
        await delete(id: summary.id)
    }

    private func delete(id: Int64) async {
        await perform {
            let rec = try await session.delete(id)
            let name = Snapshot.fileName(for: rec)
            for directory in await exports.all() {
                let url = directory.appendingPathComponent(name)
                try CoordinatedFile.remove(at: url)
                try await session.reindex(directory)
                if lastSnapshot?.standardizedFileURL == url.standardizedFileURL { lastSnapshot = nil }
            }
            try refreshRecordings()
            try refreshRecentNotes()
            try await reloadFinder()
            healthPending.remove(id)
            await removeFromHealth(rec)
        }
    }

    /// A recording with its summary, markers and chart series; nil (with `errorMessage` set
    /// on failure) if it cannot be read. The analysis runs on the database's reader, off the main actor.
    public func detail(_ id: Int64) async -> RecordingDetail? {
        var detail: RecordingDetail?
        await perform { detail = try await database.writer.read { db in try RecordingDetail.load(id, db: db) } }
        return detail
    }

    /// Saves `edit` to a finished recording and exports it again: its snapshot file is renamed
    /// with it (the old name is removed from every export folder) and every index is refreshed.
    /// Returns the reloaded detail, or nil on failure.
    public func edit(_ id: Int64, _ edit: RecordingEdit) async -> RecordingDetail? {
        var saved = false
        await perform {
            let (before, after) = try await session.edit(id, edit)
            let oldName = Snapshot.fileName(for: before)
            if oldName != Snapshot.fileName(for: after) {
                for directory in await exports.all() {
                    try CoordinatedFile.remove(at: directory.appendingPathComponent(oldName))
                }
            }
            try await writeExport(id)
            try refreshRecordings()
            saved = true
        }
        guard saved else { return nil }
        let reloaded = await detail(id)
        if lastFinished?.id == id { lastFinished = reloaded }
        return reloaded
    }

    /// Writes a finished recording's snapshot again into the current export folder.
    public func reexport(_ id: Int64) async {
        await perform { try await writeExport(id) }
    }

    /// The recording's snapshot file in the current export folder, if it is there.
    public func exportURL(for recording: Recording) async -> URL? {
        let url = await exports.url().appendingPathComponent(Snapshot.fileName(for: recording))
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    public func dismissError() {
        errorMessage = nil
    }

    // MARK: Commands (Shortcuts, Siri, Live Activity, Watch)

    /// Runs `command`. An overnight start stops at the wake time set on the Start screen.
    public func run(_ command: RemoteCommand) async -> CommandOutcome {
        switch command {
        case .start(let activity, let name):
            await startUnlessRecording(.named(activity), name: name, plan: StartPreferences.plan(from: defaults))
        case .stop:
            await stopIfRecording()
        case .mark(let text):
            await markIfRecording(text)
        case .markNext:
            await markNextIfRecording()
        }
    }

    /// Starts `activity` unless a recording is open, which keeps running: a Sleep Focus
    /// automation firing twice must not end the night.
    public func startUnlessRecording(_ activity: ActivityPreset, name: String = "",
                                     plan: OvernightPlan) async -> CommandOutcome {
        if let rec = activeRecording { return .alreadyRecording(rec) }
        await start(activity, name: name, plan: plan)
        return activeRecording.map(CommandOutcome.done) ?? failure()
    }

    public func stopIfRecording() async -> CommandOutcome {
        guard let rec = activeRecording else { return .notRecording }
        await stop()
        return isRecording ? failure() : .done(rec)
    }

    /// `text` is a label when it is one of `activePreset.markers`, otherwise a note.
    public func markIfRecording(_ text: String) async -> CommandOutcome {
        guard let rec = activeRecording else { return .notRecording }
        let count = markerCount
        if activePreset.markers.contains(text) { await marker(label: text) } else { await marker(note: text) }
        return markerCount > count ? .done(rec) : failure()
    }

    /// Marks `LiveStatus.nextMarker`, for a button that does not know the marker bar.
    public func markNextIfRecording() async -> CommandOutcome {
        guard let status = liveStatus else { return .notRecording }
        guard let label = status.nextMarker else { return .failed("This activity has no markers.") }
        return await markIfRecording(label)
    }

    private func failure() -> CommandOutcome {
        .failed(errorMessage ?? "Nothing happened.")
    }

    // MARK: Private

    /// Stops and exports the recording, by the user (`reason` nil) or by itself.
    /// A running pacer keeps running (the user may still be breathing along); the recording
    /// just logs its `pacer_stop`.
    private func finish(because reason: AutoStop?) async {
        if pacer != nil { await perform { try await session.logPacerStop() } }
        await perform {
            let directory = await exports.url()
            let rec = try await session.stop(because: reason, snapshotInto: directory)
            lastSnapshot = directory.appendingPathComponent(Snapshot.fileName(for: rec))
            activeRecording = nil
            updateBreathTracking()
            markers = []
            live = LiveMetrics()
            lastBeatAtMs = nil
            try refreshRecordings()
            if let id = rec.id { lastFinished = try await database.writer.read { db in try RecordingDetail.load(id, db: db) } }
        }
        publishStatus()
    }

    /// Writes a recording that was just kept to Apple Health, if the export is on, along with
    /// any earlier ones still pending. A failure leaves it pending (`sendPendingToHealth`): the
    /// recording and its snapshot are already safe.
    private func sendToHealth(_ finished: RecordingDetail?) async {
        guard healthOn, let id = finished?.recording.id else { return }
        healthPending.add(id)
        await sendPendingToHealth()
    }

    /// Writes every kept recording that has not reached Apple Health yet. A Watch stop with the
    /// phone locked fails (HealthKit's store stays closed until unlock), so this runs again at
    /// launch, on foreground and when protected data becomes available. A failure is logged,
    /// and shown only in the foreground, where the user can act on it.
    public func sendPendingToHealth() async {
        await writePendingToHealth()
        await refreshHealthStatus()
    }

    private func writePendingToHealth() async {
        guard healthOn, let health else { return }
        for id in healthPending.ids {
            do {
                let export = try await database.writer.read { db in try HealthExport.load(id, db: db) }
                if let export { try await health.save(export) }
                // A recording deleted or still open has nothing to write.
                healthPending.remove(id)
                Self.healthLog.info("Apple Health: wrote recording \(id)")
            } catch {
                Self.healthLog.error("Apple Health: recording \(id) left pending: \(error.localizedDescription, privacy: .public)")
                if inForeground { errorMessage = Self.healthMessage(error) }
                return
            }
        }
        // Everything is through: an earlier failure's message is out of date.
        if errorMessage?.hasPrefix(Self.healthMessagePrefix) == true { errorMessage = nil }
    }

    /// Removes a deleted recording's samples from Apple Health. Tried even with the export off,
    /// for a recording saved while it was on; then a failure (no access) is not worth reporting.
    private func removeFromHealth(_ recording: Recording) async {
        guard let health else { return }
        do { try await health.remove(key: HealthExport.key(for: recording)) } catch {
            if healthOn { errorMessage = Self.healthMessage(error) }
        }
    }

    private static let healthMessagePrefix = "Apple Health: "

    private static func healthMessage(_ error: any Error) -> String {
        healthMessagePrefix + error.localizedDescription
    }

    /// `reexport` into the current folder, `lastSnapshot` pointing at it, other folders reindexed.
    private func writeExport(_ id: Int64) async throws {
        let current = await exports.url()
        lastSnapshot = try await session.reexport(id, into: current)
        for directory in await exports.all() where directory.standardizedFileURL != current.standardizedFileURL {
            try await session.reindex(directory)
        }
    }

    /// `beats`: the HR notification's beats as the session timed them.
    private func apply(_ event: SensorEvent, beats: [TimedBeat] = []) {
        switch event.payload {
        case .heartRate(let bpm, let contact, _):
            heartRate = bpm
            self.contact = contact
            if rsaTracker != nil { for beat in beats { rsa = rsaTracker?.add(tEndMs: beat.tEndMs, rrMs: beat.rrMs) } }
            guard isRecording else { return }
            if let last = lastHeardAtMs { longestGapMs = max(longestGapMs, event.atMs - last) }
            lastHeardAtMs = event.atMs
            if !beats.isEmpty { lastBeatAtMs = event.atMs }
            beatCount += beats.count
            for beat in beats { live.add(tEndMs: beat.tEndMs, rrMs: beat.rrMs) }
        case .connected(let deviceId, let firmware):
            link = .connected(deviceId: deviceId)
            strapSeen = true
            if let firmware { self.firmware = firmware }
        case .disconnected:
            link = .disconnected
            heartRate = nil
            temperature = nil
            ppg = PpgTrace()
            movementMg = nil
            movement = MotionReducer(recordingId: 0)
            ecg = EcgTrace()
            // The tracker starts afresh by itself after the gap (`BreathTracker.gapMs`).
            breath = nil
            restartRSATracking()
        case .battery(let percent):
            battery = percent
        case .firmware(let version):
            firmware = version
        case .serialNumber(let serial):
            serialNumber = serial
        case .bluetooth(let poweredOn):
            if !poweredOn { link = .bluetoothOff; heartRate = nil }
            else if link == .bluetoothOff { link = .searching }
        case .motion(let samples):
            if breathTracker != nil { breath = breathTracker?.add(receivedAtMs: event.atMs, samples: samples) }
            if let second = movement.add(receivedAtMs: event.atMs, samples: samples).last { movementMg = second.rmsMg }
        case .ppg(let samples):
            ppg.add(samples)
        case .temperature(let reading):
            temperature = reading
        case .diagnostic:
            break
        case .ecg(let samples):
            // A batch already in flight when the stream was turned off is dropped.
            guard ecgWanted else { break }
            ecg.add(samples, receivedAtMs: event.atMs)
            if let line = ecgTally.add(samples, receivedAtMs: event.atMs, trace: ecg) {
                Self.ecgLog.notice("\(line, privacy: .public)")
            }
        }
    }

    private func loadActive(_ id: Int64) throws {
        let (rec, beats, lastHeard, markers) = try database.writer.read { db in
            (try Recording.fetchOne(db, key: id),
             try Beat.filter(sql: "recording_id = ?", arguments: [id]).order(sql: "id").fetchAll(db),
             try Int64.fetchOne(db, sql: "SELECT MAX(received_at_ms) FROM notification WHERE recording_id = ?",
                                arguments: [id]),
             try RecordingEvent.fetchAll(db, sql: "SELECT * FROM event WHERE recording_id = ? AND kind = 'marker' ORDER BY at_ms, id",
                                         arguments: [id]))
        }
        activeRecording = rec
        beatCount = beats.count
        live = LiveMetrics()
        for beat in beats { live.add(beat) }
        lastHeardAtMs = lastHeard
        lastBeatAtMs = nil
        self.markers = markers
        longestGapMs = 0
    }

    private func refreshRecordings() throws {
        recordings = try database.writer.read { try RecordingSummary.all($0) }
    }

    private func refreshRecentNotes() throws {
        recentNotes = try database.writer.read { try RecordingEvent.recentNotes($0, limit: Self.recentNoteLimit) }
    }

    private func save(_ edited: MarkerPresets) async {
        await perform {
            try edited.save(to: defaults)
            markerPresets = edited
            await session.use(edited)
        }
        publishStatus()
    }

    /// The strap streams ECG only while someone can see it: the pacer screen, ECG on, app in
    /// front. The H10 keeps a stream it was never told to stop running until its battery dies.
    private var ecgWanted: Bool { pacerScreenShown && ecgShown && inForeground }

    private func updateECGStreaming() {
        if !ecgWanted {
            ecg = EcgTrace()
            ecgTally = EcgTally()
        }
        source?.setECGStreaming(ecgWanted)
    }

    /// The measured breath, like the ECG, is followed only while someone can see it.
    private var breathWanted: Bool { pacer != nil && pacerScreenShown && breathOn && inForeground }

    /// Starts or drops the breath tracker; the strap streams motion while recording or tracking.
    private func updateBreathTracking() {
        if breathWanted, let pacer {
            if breathTracker == nil { breathTracker = BreathTracker(pacer: pacer) }
        } else {
            breathTracker = nil
            breath = nil
        }
        source?.setMotionStreaming(isRecording || breathWanted)
    }

    /// HR against the breath, like the ECG, is followed only while someone can see it.
    private var rsaWanted: Bool { pacer != nil && pacerScreenShown && rsaShown && inForeground }

    /// Starts or drops the RSA tracker. It needs no stream of its own: HR always streams.
    private func updateRSATracking() {
        if rsaWanted, let pacer {
            if rsaTracker == nil { rsaTracker = RSATracker(pacer: pacer) }
        } else {
            rsaTracker = nil
            rsa = nil
        }
    }

    /// Forgets the beats so far: after a disconnect the next beats start a new trace.
    private func restartRSATracking() {
        rsaTracker = nil
        rsa = nil
        updateRSATracking()
    }

    private func updateStreams() {
        updateECGStreaming()
        updateBreathTracking()
        updateRSATracking()
    }

    private func publishStatus() {
        guard let display else { return }
        let status = liveStatus
        if throttle.admit(status, atMs: clock.nowMs()) { display.show(status) }
    }

    private func perform(_ body: () async throws -> Void) async {
        do { try await body() } catch { errorMessage = String(describing: error) }
    }
}
