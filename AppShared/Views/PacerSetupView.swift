import StrapLogCore
import SwiftUI

/// The pacer screen with no pacer running: pick a rate and an inhale:exhale ratio (the model's
/// `pacerRate` and `pacerRatio`, both remembered) and start it. Shows your resonance rate once
/// there is one, with a button to pace at it.
struct PacerSetupView: View {
    let model: RecorderModel
    let display: BreathingSessionDisplay

    var body: some View {
        if let resonance = display.resonance {
            HStack {
                Text(Formats.resonanceRate(resonance)).font(.subheadline)
                    .accessibilityIdentifier("resonanceRate")
                Spacer()
                if display.offersUseResonance {
                    Button("Use") { model.setPacerRate(resonance.rate) }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("resonanceRateUse")
                }
            }
        }
        Stepper(value: rate, in: BreathingPacer.rates, step: BreathingPacer.rateStep) {
            Text(Formats.rate(model.pacerRate)).monospacedDigit()
        }
        Picker("Inhale to exhale", selection: ratio) {
            ForEach(BreathRatio.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("pacerRatio")
        Button {
            Task { await model.startPacer(breathsPerMinute: model.pacerRate, ratio: model.pacerRatio) }
        } label: {
            Label("Start pacer", systemImage: "wind").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("pacerStart")
    }

    private var ratio: Binding<BreathRatio> {
        Binding(get: { model.pacerRatio }, set: { model.setPacerRatio($0) })
    }

    private var rate: Binding<Double> {
        Binding(get: { model.pacerRate }, set: { model.setPacerRate($0) })
    }
}
