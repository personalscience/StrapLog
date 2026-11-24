import StrapLogCore
import SwiftUI

/// The Breathe tab: your rate, the rate and ratio, and Start, which opens
/// `BreathingSessionScreen` over everything; with a `training` runner, the Training panel and
/// finder result below. While the pacer runs, a way back to the session instead of the setup.
/// The pacer's switches live in Settings (`PacerOptions`).
struct BreatheScreen: View {
    let model: RecorderModel
    var training: TrainingRunner?

    var body: some View {
        let display = BreathingSessionDisplay(model: model, trainingRuns: training?.isRunning == true,
                                              device: AppBrand.current.device)
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if display.showsSetup {
                        PacerSetupView(model: model, display: display)
                    } else if display.pacer != nil || training?.isRunning == true {
                        Button {
                            model.showPacerScreen(true)
                        } label: {
                            Label("Back to the session", systemImage: "wind").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .accessibilityIdentifier("pacerResume")
                    }
                    if let training { TrainingPanel(runner: training) }
                }
                .padding()
            }
            .navigationTitle("Breathing pacer")
        }
    }
}
