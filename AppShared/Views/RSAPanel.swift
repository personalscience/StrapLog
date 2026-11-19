import StrapLogCore
import SwiftUI

/// Heart follows breath, compact: the trace, where HR peaks, and the per-breath bars, under the
/// running pacer while `RecorderModel.rsaShown`. Swing and sync are in `FollowGauges`.
struct RSAPanel: View {
    let reading: RSAReading?
    let pacer: BreathingPacer
    let connected: Bool

    var body: some View {
        VStack(spacing: 10) {
            if let reading {
                RSATraceView(reading: reading, pacer: pacer)
                RSAPeakView(reading: reading, pacer: pacer)
                RSABreathBars(breaths: reading.breaths, topBpm: reading.barTopBpm)
            }
            if let waiting = Formats.rsaWaiting(reading, connected: connected, device: AppBrand.current.device) {
                Text(waiting)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("rsaWaiting")
            }
        }
    }
}
