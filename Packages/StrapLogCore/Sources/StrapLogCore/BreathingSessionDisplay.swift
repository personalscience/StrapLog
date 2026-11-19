import HRVKit


/// What the pacer screen shows, read from the model in one place (straplog-ffr.1): which parts
/// are visible, which buttons are offered, and every line of text the views used to build
/// inline. The views only lay it out. `device` is the sensor's noun (`AppBrand.current.device`,
/// e.g. `strap`), which Core does not know.
public struct BreathingSessionDisplay: Equatable {
    /// How much room the flower gets on the session screen, which does not scroll: it gives way
    /// first to the RSA panel and the ECG strip below it.
    public enum FlowerSize: Sendable, Equatable {
        case full, compact, small
    }

    /// No pacer and no Training run: pick a rate and ratio and start.
    public let showsSetup: Bool
    /// Your resonance rate above the stepper, with a sensor that has beat-accurate RR.
    public let resonance: ResonanceResult?
    /// Whether the Use button sets the pacer to `resonance` (hidden once it is the pacer's rate).
    public let offersUseResonance: Bool
    /// A running pacer: the flower, the heart rate and (unless Training runs it) Stop and Record.
    public let pacer: BreathingPacer?
    public let flower: FlowerSize
    /// The flower pulses on each ECG beat.
    public let pulsesOnBeat: Bool
    /// The flower follows the measured breath, captioned by `breathCaption`.
    public let followsBreath: Bool
    /// Under the flower with My breath on until In step reads, e.g. `Waiting for the strap…`;
    /// nil when it is off or the Breath gauge has a number.
    public let breathCaption: String?
    /// e.g. `62 bpm`, or `-- bpm` with no reading.
    public let heartRate: String
    /// e.g. `Stop pacer (6.0/min)`; nil when no pacer runs or a Training run owns it.
    public let stopTitle: String?
    /// Record this session: a pacer runs, no recording is open, and no Training run owns it.
    public let offersRecord: Bool
    /// The Heart follows breath panel under the flower.
    public let showsRSA: Bool
    /// The Breath gauge (My breath on, a pacer running): how closely the breath follows the
    /// pacer, e.g. `72%`, or `—` until there is half a minute of it.
    public let breathGauge: String?
    /// The Heart gauge (the RSA panel shown): how much of the heart rate follows the breath,
    /// e.g. `88%`, or `—` before the first fit.
    public let heartGauge: String?
    /// Under each gauge: what it measures and from where it counts as following (straplog-b1i).
    public let breathGaugeCaption = "following the pacer (\(SessionHelp.percent(FollowVerdict.breathMin))+)"
    public let heartGaugeCaption = "following your breath (\(SessionHelp.percent(FollowVerdict.heartMin))+)"
    /// Under the swing in the Heart gauge.
    public let swingCaption = "swing · higher is better"
    /// Under the gauges once both read (`FollowVerdict`).
    public let verdict: FollowVerdict?
    /// The help sheet behind the screen's `?`: the parts on screen, explained.
    public let help: [SessionHelpEntry]
    /// The ECG strip, or `ecgWaiting` in its place until samples arrive.
    public let showsECG: Bool
    /// e.g. `Waiting for ECG…`; nil once samples arrive or with ECG off.
    public let ecgWaiting: String?
    /// The Heartbeat (ECG) and Heart follows breath switches, by what the sensor can do.
    public let offersECG: Bool
    public let offersRSA: Bool
    /// The switches' second lines.
    public let ecgDetail: String
    public let rsaDetail = "Your heart rate beat by beat against the pacer: how much it swings with each breath, and how closely it follows"
    public let breathDetail: String

    @MainActor
    public init(model: RecorderModel, trainingRuns: Bool, device: String) {
        let pacer = model.pacer
        let connected = model.link.isConnected
        showsSetup = pacer == nil && !trainingRuns
        resonance = model.capabilities.beatToBeat ? model.resonance : nil
        offersUseResonance = resonance.map { model.pacerRate != $0.rate } ?? false
        self.pacer = pacer
        let below = [model.rsaShown && pacer != nil, model.ecgShown].filter { $0 }.count
        flower = below == 0 ? .full : below == 1 ? .compact : .small
        pulsesOnBeat = model.ecgShown
        followsBreath = model.breathOn
        // Once In step reads, the Breath gauge shows it; the caption is for the states before.
        breathCaption = !model.breathOn || model.breath?.inStep != nil ? nil
            : model.breath?.caption ?? (connected ? "Waiting for the \(device)…" : "Your breath needs the \(device) connected")
        heartRate = model.heartRate.map { "\($0) bpm" } ?? "-- bpm"
        stopTitle = trainingRuns ? nil : pacer.map { "Stop pacer (\($0.rateText))" }
        offersRecord = pacer != nil && !model.isRecording && !trainingRuns
        showsRSA = model.rsaShown && pacer != nil
        let breathFollow = model.breath?.inStep, heartFollow = model.rsa?.fit?.sync
        breathGauge = model.breathOn && pacer != nil ? Self.percent(breathFollow) : nil
        heartGauge = showsRSA ? Self.percent(heartFollow) : nil
        verdict = breathGauge != nil && heartGauge != nil ? FollowVerdict(breath: breathFollow, heart: heartFollow) : nil
        showsECG = model.ecgShown
        help = SessionHelp.entries(device: device, breath: model.breathOn, rsa: showsRSA, ecg: model.ecgShown)
        ecgWaiting = !model.ecgShown || !model.ecg.isEmpty ? nil
            : connected ? "Waiting for ECG…" : "ECG needs the \(device) connected"
        offersECG = model.capabilities.ecg
        offersRSA = model.capabilities.beatToBeat
        ecgDetail = "The \(device)'s live ECG, with a pulse on each beat"
        breathDetail = "The flower follows your breathing, read by the \(device); the dashed ring is the pacer"
    }

    private static func percent(_ fraction: Double?) -> String {
        fraction.map { "\(Int((max(0, $0) * 100).rounded()))%" } ?? "—"
    }
}
