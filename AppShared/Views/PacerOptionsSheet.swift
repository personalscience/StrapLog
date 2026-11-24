import StrapLogCore
import SwiftUI

/// The pacer's switches over a running session, so changing one never leaves the session.
struct PacerOptionsSheet: View {
    let model: RecorderModel
    let display: BreathingSessionDisplay

    var body: some View {
        NavigationStack {
            Form { PacerOptions(model: model, display: display) }
                .navigationTitle("Breathing pacer")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { model.showPacerOptions(false) }
                            .accessibilityIdentifier("pacerOptionsDone")
                    }
                }
        }
    }
}
