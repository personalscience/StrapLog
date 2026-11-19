import HRVKit

/// What each part of the breathing session screen shows and what reads as good, for the help
/// sheet behind the screen's `?` (straplog-b1i). Only the parts on screen are listed, in screen
/// order. ArmLog has no Guide, so this is the in-app explanation for both apps; the Guide's
/// *Watching while you breathe* and *Breath and Heart* keep the long form.
public enum SessionHelp {
    public static func entries(device: String, breath: Bool, rsa: Bool, ecg: Bool) -> [SessionHelpEntry] {
        let breathMin = percent(FollowVerdict.breathMin), heartMin = percent(FollowVerdict.heartMin)
        var all: [SessionHelpEntry] = [
            SessionHelpEntry("Flower", breath
                ? "Follows your own breathing, read by the \(device)'s motion sensor. The dashed ring is the pacer: match it, or the chimes. The number under Breathe in counts down that half of the breath."
                : "Opens as you breathe in and closes as you breathe out: follow it, or the chimes. The number under Breathe in counts down that half of the breath."),
        ]
        if breath {
            all.append(SessionHelpEntry("Breath",
                "How closely your breathing has matched the pacer over the last minute. \(breathMin) or more counts as following. It learns which way is \"in\" in the first 20 seconds, so follow the pacer closely at the start, and hold still: movement drowns out the breath."))
        }
        if rsa {
            all.append(SessionHelpEntry("Heart",
                "How much of your heart rate's rise and fall over the last 4 breaths keeps time with the pacer. \(heartMin) or more counts as following; breathing that is followed usually reads 60–90%, a breath hold or the wrong pace 10–30%."))
            all.append(SessionHelpEntry("Swing",
                "How far your heart rate rises and falls with each breath, over the last 4 breaths, in beats per minute. Higher is better: it is largest at your resonance rate. It is smaller in older hearts, so compare it with your own sessions, not someone else's."))
        }
        if breath && rsa {
            all.append(SessionHelpEntry("The line under the gauges",
                "Reads Breath and Heart together. Both following is what you want. Breathing well while the heart doesn't follow can mean a rate far from your resonance rate, tension, or missed beats."))
        }
        if ecg {
            all.append(SessionHelpEntry("ECG",
                "The \(device)'s live ECG, a second or so late, with a line at each turn of the breath. For watching only: it isn't saved."))
        }
        if rsa {
            all.append(SessionHelpEntry("Heart rate chart",
                "Your heart rate over the last minute, one dot per beat, over the pacer's breath (shaded, full lungs at the top). Teal lines start each in-breath, indigo lines each out-breath. You want big, even waves that top out near the indigo lines."))
            all.append(SessionHelpEntry("HR peaks",
                "When in each breath your heart rate tops out, against the start of the out-breath. At resonance it peaks just after you start breathing out; Aim gives that point for this pace and ratio. Green is on target, orange close, red off, grey when there is too little rhythm to judge. A second or two off is fine while Heart is high."))
            all.append(SessionHelpEntry("Bars",
                "One bar per breath, newest on the right: that breath's highest minus lowest heart rate. The label gives the height of a full bar. A missing bar means that breath had too few clean beats to measure."))
        }
        return all
    }

    /// e.g. `60%`.
    public static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }
}
