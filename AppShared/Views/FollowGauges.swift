import StrapLogCore
import SwiftUI

/// The session screen's two gauges (straplog-ffr.3), side by side: **Breath**, how closely your
/// breathing follows the pacer (My breath), and **Heart**, how much of your heart rate follows
/// your breath (Heart follows breath), with the swing beneath. One verdict line under both
/// once both read (`FollowVerdict`).
struct FollowGauges: View {
    let display: BreathingSessionDisplay
    /// The RSA fit's swing, e.g. `9.9 bpm`.
    let swing: String

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                if let breath = display.breathGauge {
                    tile("Breath", value: breath, caption: display.breathGaugeCaption, id: "gaugeBreath")
                }
                if let heart = display.heartGauge {
                    tile("Heart", value: heart, caption: display.heartGaugeCaption, id: "rsaSync") {
                        Text(swing).font(.callout.monospacedDigit().bold()).accessibilityIdentifier("rsaSwing")
                        Text(display.swingCaption).font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            if let verdict = display.verdict {
                Text(verdict.text)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)   // whole sentence; the strips yield instead
                    .accessibilityIdentifier("followVerdict")
            }
        }
    }

    private func tile(_ title: String, value: String, caption: String, id: String,
                      @ViewBuilder extra: () -> some View = { EmptyView() }) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption.bold()).foregroundStyle(.secondary)
            Text(value).font(.title.monospacedDigit().bold()).accessibilityIdentifier(id)
            Text(caption).font(.caption2).foregroundStyle(.secondary)
            extra()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
    }
}
