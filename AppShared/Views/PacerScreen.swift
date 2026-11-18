import StrapLogCore
import SwiftUI

/// The pacer on a screen of its own, shown in place of Home or Recording while
/// `RecorderModel.pacerScreenShown`; the toolbar's wind button goes back and forth, and a
/// running pacer keeps going behind the other screens. It composes `PacerSetupView` (pick a rate
/// and ratio and start) or `PacerRunningView` (follow it and stop it) with the panels and
/// toggles. With Heartbeat on, the strap streams its ECG while this screen is up, shown as a
/// strip with the breath's turns marked, and the flower pulses on each beat. With Heart follows
/// breath on (a sensor with beat-accurate RR), `RSAPanel` shows HR against the breath and the
/// flower shrinks to make room. With a `training`
/// runner, the Training panel sits on top, and while a run is going the runner alone
/// starts and stops the pacer and the recording.
struct PacerScreen: View {
    let model: RecorderModel
    var training: TrainingRunner?

    var body: some View {
        let display = BreathingSessionDisplay(model: model, trainingRuns: training?.isRunning == true,
                                              device: AppBrand.current.device)
        ScrollView {
            VStack(spacing: 20) {
                if let training { TrainingPanel(runner: training) }
                if let pacer = display.pacer {
                    PacerRunningView(model: model, pacer: pacer, display: display)
                } else if display.showsSetup {
                    PacerSetupView(model: model, display: display)
                }
                if display.showsRSA, let pacer = display.pacer {
                    RSAPanel(reading: model.rsa, pacer: pacer, connected: model.link.isConnected)
                }
                if display.showsECG {
                    if let waiting = display.ecgWaiting {
                        Text(waiting)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 110)
                            .accessibilityIdentifier("ecgWaiting")
                    } else {
                        EcgStripView(trace: model.ecg, pacer: display.pacer)
                    }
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
