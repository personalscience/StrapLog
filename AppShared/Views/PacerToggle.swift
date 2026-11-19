import StrapLogCore
import SwiftUI

/// Toolbar button for the pacer: back to a running session, else the setup in and out. Filled
/// while the pacer runs, so a pacer left running behind Home or Recording stays visible.
struct PacerToggle: View {
    let model: RecorderModel

    var body: some View {
        Button(model.pacerSetupShown && model.pacer == nil ? "Close pacer" : "Pacer", systemImage: "wind") {
            model.togglePacer()
        }
        .symbolVariant(model.pacer != nil ? .circle.fill : .none)
        .accessibilityIdentifier("pacerToggle")
    }
}
