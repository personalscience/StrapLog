import StrapLogCore
import SwiftUI

/// A resonance curve as one bar per rate (`ResonanceCurve`): bars in the answer's range are
/// tinted and the rate to pace at is drawn solid, so the range reads at a glance.
struct FinderCurveView: View {
    let curve: ResonanceCurve
    private let barHeight: CGFloat = 56

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(curve.bars, id: \.rate) { bar in
                VStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(bar.inRange ? Color.accentColor.opacity(bar.isCenter ? 1 : 0.45) : Color.secondary.opacity(0.3))
                        .frame(height: max(3, barHeight * bar.share))
                    Text(Formats.finderBarRate(bar))
                        .font(.caption2.monospacedDigit())
                        .fontWeight(bar.isCenter ? .bold : .regular)
                        .foregroundStyle(bar.inRange ? .primary : .secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: barHeight + 18, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Swing by breathing rate")
        .accessibilityIdentifier("finderCurve")
    }
}
