import HRVKit
import StrapLogCore
import SwiftUI

/// Where HR peaks in the breath, coloured by `RSAJudgement` and named in words, with the target
/// for this pace and ratio beneath (straplog-b1i). Swing and sync are in the session screen's
/// Heart gauge (`FollowGauges`).
struct RSAPeakView: View {
    let reading: RSAReading
    let pacer: BreathingPacer

    var body: some View {
        if let fit = reading.fit {
            VStack(spacing: 0) {
                Text(Formats.rsaPeakLine(fit, pacer: pacer))
                    .font(.footnote)
                    .foregroundStyle(color(reading.judgement))
                    .accessibilityIdentifier("rsaPeak")
                Text(Formats.rsaPeakAim(pacer))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("rsaPeakAim")
            }
        }
    }

    private func color(_ judgement: RSAJudgement?) -> Color {
        switch judgement {
        case .onTarget: .green
        case .near: .orange
        case .off: .red
        case .noRhythm, nil: .secondary
        }
    }
}
