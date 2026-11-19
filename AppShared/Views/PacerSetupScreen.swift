import StrapLogCore
import SwiftUI

/// The pacer's setup, shown in place of Home or Recording while
/// `RecorderModel.pacerSetupShown` (straplog-ffr.2): your rate, the rate and ratio, Start, the
/// switches for what the session screen shows, and, with a `training` runner, the Training panel
/// and finder result, which live only here. Start opens `BreathingSessionScreen` over it.
struct PacerSetupScreen: View {
    let model: RecorderModel
    var training: TrainingRunner?

    var body: some View {
        let display = BreathingSessionDisplay(model: model, trainingRuns: training?.isRunning == true,
                                              device: AppBrand.current.device)
        ScrollView {
            VStack(spacing: 20) {
                Text("Breathing pacer").font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if let training { TrainingPanel(runner: training) }
                if display.showsSetup {
                    PacerSetupView(model: model, display: display)
                } else if display.pacer != nil || training?.isRunning == true {
                    Button("Back to the session", systemImage: "wind") { model.showPacerScreen(true) }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("pacerResume")
                }
                Toggle("Sound", isOn: .init(get: { model.pacerSound }, set: { model.setPacerSound($0) }))
                    .accessibilityIdentifier("pacerSound")
                if display.offersECG {
                    Toggle(isOn: .init(get: { model.ecgOn }, set: { model.setECG($0) })) {
                        Text("Heartbeat (ECG)")
                        Text(display.ecgDetail)
                    }
                    .accessibilityIdentifier("pacerECG")
                }
                if display.offersRSA {
                    Toggle(isOn: .init(get: { model.rsaOn }, set: { model.setRSA($0) })) {
                        Text("Heart follows breath")
                        Text(display.rsaDetail)
                    }
                    .accessibilityIdentifier("pacerRSA")
                }
                Toggle(isOn: .init(get: { model.breathOn }, set: { model.setBreath($0) })) {
                    Text("My breath")
                    Text(display.breathDetail)
                }
                .accessibilityIdentifier("pacerBreath")
            }
            .padding()
        }
    }
}
