/// A training session as data: what is said, what is paced, and for how long (ArmLog's
/// Training mode, run by `TrainingRunner`). Every step follows the chimes, holds, or moves;
/// tests on the data enforce the rules the analysis relies on (`TrainingScriptTests`).
public struct TrainingScript: Sendable, Equatable {
    public let name: String
    public let version: Int
    /// The name of the recording a run starts.
    public let recordingName: String
    /// Whether the run's recording keeps every accelerometer sample (`acc`), for replaying the
    /// breath tracker; only the armband scripts need it.
    public let rawMotion: Bool
    /// Whether a run's answer is your resonance rate: said at the end and kept
    /// (`TrainingRunner`). Only the resonance finder; other scripts that pace several rates
    /// (the calibration) rank them on the detail screen but do not claim to have found it.
    public let findsResonance: Bool
    /// Whether the paced steps after the warm-up are run in a random order (`shuffled`), so no
    /// rate is always the early, fresh one or the late, relaxed one (straplog-u0h.3).
    public let shufflesPaced: Bool
    public let steps: [TrainingStep]

    public init(name: String, version: Int, recordingName: String, rawMotion: Bool, findsResonance: Bool = false,
                shufflesPaced: Bool = false, steps: [TrainingStep]) {
        self.name = name
        self.version = version
        self.recordingName = recordingName
        self.rawMotion = rawMotion
        self.findsResonance = findsResonance
        self.shufflesPaced = shufflesPaced
        self.steps = steps
    }

    /// This script with its scored paced steps (every paced step but the warm-up) in a random
    /// order; the intro, the warm-up and any quiet step keep their places.
    public func shuffled(using generator: inout some RandomNumberGenerator) -> TrainingScript {
        let scored = steps.indices.filter { steps[$0].pacerRate != nil && steps[$0].label != Self.warmUpLabel }
        var order = scored.map { steps[$0] }
        order.shuffle(using: &generator)
        var out = steps
        for (slot, step) in zip(scored, order) { out[slot] = step }
        return TrainingScript(name: name, version: version, recordingName: recordingName, rawMotion: rawMotion,
                              findsResonance: findsResonance, shufflesPaced: shufflesPaced, steps: out)
    }

    /// The first marker's note, e.g. `calibration v1`.
    public var stamp: String { "\(name) v\(version)" }

    /// The planned length, lead-ins included.
    public var totalMs: Int64 { steps.reduce(0) { $0 + $1.totalMs } }

    /// The label of the marker that opens every run.
    public static let introLabel = "training"
    /// The label of the marker that closes a finished run.
    public static let endLabel = "end"
    /// The label of a warm-up step: paced like the rest, but its run is not scored
    /// (`RecordingDetail.resonance`), because entrainment is still building.
    public static let warmUpLabel = "warmup"
    /// The label of the marker logged when a run stops early.
    public static let abortedLabel = "aborted"
    /// The prefix of a finder step's label for a scored rate (`follow_5.5`).
    public static let followPrefix = "follow_"

    /// Whether `label` is one a finder script's own steps log, not a marker you added by hand.
    public static func isFinderStep(label: String?) -> Bool {
        guard let label else { return false }
        return label == introLabel || label == warmUpLabel || label.hasPrefix(followPrefix)
    }

    private static func intro(_ text: String) -> TrainingStep {
        .quiet(introLabel, say: text, seconds: 10)
    }

    private static let tenMore = TrainingLine(afterMs: 20_000, text: "Ten more.")

    /// The breath-tracker calibration protocol, ~19 min: each paced step is a cold-started
    /// tracker's transient plus at least one full 60 s window, and at least 8 breaths.
    public static let calibration = TrainingScript(name: "calibration", version: 1, recordingName: "breath calibration",
                                                rawMotion: true, steps: [
        intro("Training session. Rest both arms on the armrests and keep still. Breathe naturally; I'll tell you each step."),
        .quiet("settle", say: "Breathe naturally.", seconds: 90),
        .paced("follow_6", say: "Follow the chimes, six breaths a minute.", rate: 6, seconds: 180),
        .paced("follow_10", say: "Faster now: ten a minute.", rate: 10, seconds: 120),
        .paced("follow_4.5", say: "Slow now: four and a half a minute.", rate: 4.5, seconds: 120),
        .paced("follow_8", say: "Eight a minute.", rate: 8, seconds: 120, lines: [
            TrainingLine(afterMs: TrainingStep.lastBreathMs(seconds: 120, rate: 8), text: "After this breath out, hold."),
        ]),
        .quiet("hold_1", say: "Hold.", seconds: 30, lines: [tenMore]),
        .paced("recover_1", say: "Breathe.", rate: 6, seconds: 60, leadInMs: 0, lines: [
            TrainingLine(afterMs: TrainingStep.lastBreathMs(seconds: 60, rate: 6), text: "After this breath out, hold again."),
        ]),
        .quiet("hold_2", say: "Hold.", seconds: 30, lines: [tenMore]),
        .paced("recover_2", say: "Breathe.", rate: 6, seconds: 60, leadInMs: 0),
        .quiet("move", say: "Move the arm with the band about freely.", seconds: 20, lines: [
            TrainingLine(afterMs: 15_000, text: "Settle, arms back on the armrests."),
        ]),
        .paced("after_move", say: "Follow the chimes again, six a minute.", rate: 6, seconds: 120),
        // A longer lead-in: the arm moves to the thigh and settles before the chimes.
        .paced("armpos", say: "Rest the arm with the band on your thigh, then follow the chimes.", rate: 6,
               seconds: 120, leadInMs: 10_000),
    ])

    /// A 2-minute device check: hear the voice, try one hold after the out-breath.
    public static let rehearsal = TrainingScript(name: "rehearsal", version: 1, recordingName: "breath calibration",
                                              rawMotion: true, steps: [
        intro("Rehearsal. Keep still and breathe naturally."),
        .quiet("settle", say: "Breathe naturally.", seconds: 20),
        .paced("follow_6", say: "Follow the chimes, six breaths a minute.", rate: 6, seconds: 40, lines: [
            TrainingLine(afterMs: TrainingStep.lastBreathMs(seconds: 40, rate: 6), text: "After this breath out, hold."),
        ]),
        .quiet("hold_1", say: "Hold.", seconds: 30, lines: [tenMore]),
        .paced("recover_1", say: "Breathe.", rate: 6, seconds: 30, leadInMs: 0),
    ])

    /// The rates a full sweep paces, fastest first before shuffling. 7 /min is gone: it had the
    /// lowest swing in 5 of 6 runs, and the literature starts at 6.5.
    public static let sweepRates: [Double] = [6.5, 6, 5.5, 5, 4.5]

    private static let warmUp = TrainingStep.paced(warmUpLabel, say: "Warm up. Six breaths a minute. This part is not scored.",
                                                    rate: 6, seconds: 60)

    private static func finderSteps(intro line: String, rates: [Double]) -> [TrainingStep] {
        [intro(line), warmUp] + rates.map { rate in
            let said = SpokenRate.words(rate)
            return .paced(followPrefix + String(format: "%g", rate), say: said.prefix(1).uppercased() + said.dropFirst() + ".",
                          rate: rate, seconds: 120)
        }
    }

    /// The resonance finder (straplog-9fr.7, reworked in straplog-u0h.3), ~12 min: a minute of
    /// warm-up at 6 /min that is not scored, then 2 min at each of `sweepRates` in a random
    /// order, each a whole number of breaths. Afterwards the recording's pacer runs are ranked by
    /// median swing (`ResonanceRanking`) and pooled with earlier runs (`ResonanceEstimate`).
    public static let resonance = TrainingScript(
        name: "resonance", version: 2, recordingName: "resonance finder", rawMotion: false, findsResonance: true,
        shufflesPaced: true,
        steps: finderSteps(intro: "Resonance finder. Sit still and follow the chimes. The rate changes every two minutes.",
                           rates: sweepRates))

    /// A short check around a found rate (Shaffer & Meehan's fine-tuning step), ~8 min: the same
    /// warm-up, then 2 min each at the three rates centered on `rate` (kept inside the pacer's
    /// range), in a random order. Its recording pools with the sweeps.
    public static func recheck(around rate: Double) -> TrainingScript {
        let lowest = BreathingPacer.rates.lowerBound, step = BreathingPacer.rateStep
        let first = max(lowest, min(rate - step, BreathingPacer.rates.upperBound - 2 * step))
        return TrainingScript(
            name: "resonance recheck", version: 1, recordingName: "resonance finder", rawMotion: false,
            findsResonance: true, shufflesPaced: true,
            steps: finderSteps(intro: "Resonance re-check. Sit still and follow the chimes. The rate changes every two minutes.",
                               rates: [first, first + step, first + 2 * step]))
    }

    /// Every script, for the rules in `TrainingScriptTests`; each app offers its own list.
    public static let all = [calibration, rehearsal, resonance, recheck(around: 5.5)]
}
