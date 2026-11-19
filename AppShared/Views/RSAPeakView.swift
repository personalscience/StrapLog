import HRVKit
import StrapLogCore
import SwiftUI

/// Where HR peaks in the breath, coloured by `RSAJudgement`. Swing and sync are in the session
/// screen's Heart gauge (`FollowGauges`).
struct RSAPeakView: View {
    let reading: RSAReading
    let pacer: BreathingPacer

    var body: some View {
        if let fit = reading.fit {
            Text(Formats.rsaPeak(fit, pacer: pacer))
                .font(.footnote)
                .foregroundStyle(color(reading.judgement))
                .accessibilityIdentifier("rsaPeak")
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
