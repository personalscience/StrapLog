import StrapLogCore
import SwiftUI

/// The pacer's standing switches: its tones, and what the session screen shows. Rows for a
/// `Form`, used by Settings and by the sheet over a running session.
struct PacerOptions: View {
    let model: RecorderModel
    let display: BreathingSessionDisplay

    var body: some View {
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
}
