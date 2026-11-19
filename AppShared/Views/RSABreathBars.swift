import HRVKit
import StrapLogCore
import SwiftUI

/// One bar per recent pacer breath, oldest on the left: that breath's HR max − min, under a label
/// giving a full bar's height (straplog-b1i). A breath too gappy to measure is an empty slot, never
/// a zero; a slot no breath has reached yet is a faint stub, so the row reads as filling up.
struct RSABreathBars: View {
    let breaths: [BreathSwing]
    let topBpm: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Formats.rsaBarsCaption(topBpm: topBpm))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("rsaBarsCaption")
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(0..<RSATracker.keptBreaths, id: \.self) { slot in
                    let index = slot - (RSATracker.keptBreaths - breaths.count)
                    if index < 0 {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(.quaternary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 3)
                    } else {
                        let swing = breaths[index].swing
                        RoundedRectangle(cornerRadius: 2)
                            .fill(swing == nil ? Color.clear : Color.pink.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .frame(height: 44 * CGFloat(min(1, (swing ?? 0) / topBpm)))
                    }
                }
            }
            .frame(height: 44, alignment: .bottom)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Heart rate swing per breath")
            .accessibilityIdentifier("rsaBars")
        }
    }
}
