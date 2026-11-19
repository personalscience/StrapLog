/// One line under the session screen's Breath and Heart gauges (straplog-ffr.3): the four ways
/// the two can read together, as the Guide's *In step and Sync* lists them. Breath is how
/// closely the measured breath follows the pacer (`BreathReading.inStep`), Heart how much of the
/// heart rate's movement follows the breath (the RSA fit's sync).
public enum FollowVerdict: Sendable, Equatable {
    /// Both follow: what you want.
    case together
    /// Breathing with the pacer, but the heart is not following it.
    case heartLags
    /// Neither: off the pacer.
    case offPacer
    /// The heart keeps the pace but the breath reads off: drifted, or the sensor misreads it.
    case breathUnread

    /// Breath counts as following from here. On the 261115 calibration replay the arm's live
    /// stream read 0.54–0.80 following the pacer at every rate, and −0.02–0.08 (or never
    /// calibrated) against a pacer at the wrong rate: this is the middle of that gap.
    public static let breathMin = 0.3
    /// Heart counts as following from here: the finder's gate (`ResonanceRanking.minSync`);
    /// followed steps read 0.6–0.9, holds and wrong rates 0.1–0.3 (`RSAJudgement.minSync`).
    public static let heartMin = ResonanceRanking.minSync

    /// Nil until both are measured.
    public init?(breath: Double?, heart: Double?) {
        guard let breath, let heart else { return nil }
        switch (breath >= Self.breathMin, heart >= Self.heartMin) {
        case (true, true): self = .together
        case (true, false): self = .heartLags
        case (false, false): self = .offPacer
        case (false, true): self = .breathUnread
        }
    }

    public var text: String {
        switch self {
        case .together: "Breathing with the pacer, and your heart is following."
        case .heartLags: "Breathing well, but your heart isn't following yet. Keep going, or try another rate."
        case .offPacer: "Off the pacer. Slow down and match the chimes."
        case .breathUnread: "Your heart is keeping the pace. Check the dashed ring: drifted, or the sensor is misreading your breath."
        }
    }
}
