import StrapLogCore
import SwiftUI

/// The finder's result (straplog-u0h.4): the pooled estimate with its curve and range, what to
/// do next, and which runs counted and which were dropped and why.
struct FinderResultView: View {
    let finder: FinderStatus
    let prompt: TrainingRunner.FinderPrompt?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let estimate = finder.estimate {
                Text(estimate.summary).font(.headline.monospacedDigit())
                    .accessibilityIdentifier("finderEstimate")
                FinderCurveView(curve: ResonanceCurve(estimate.pooled))
            }
            if let prompt {
                Text(Formats.finderAdvice(prompt)).font(.subheadline)
                    .accessibilityIdentifier("trainingFindRate")
            }
            if !finder.runs.isEmpty {
                DisclosureGroup("Runs") {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(finder.runs, id: \.recordingId) { run in
                            Text(Formats.finderRun(run)).font(.footnote)
                                .foregroundStyle(run.verdict == .counted ? .primary : .secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.footnote)
                .accessibilityIdentifier("finderRuns")
            }
        }
    }
}
