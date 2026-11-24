import StrapLogCore
import SwiftUI

/// Settings' Markers section: one row per activity, each opening that activity's marker
/// buttons to edit. (A long press on the bar while recording opens the same editor.) The
/// screen presents `MarkerPresetEditor` for `editing`: a sheet hung on a `Section` is applied
/// to every row and never opens.
struct MarkerSettingsSection: View {
    let model: RecorderModel
    @Binding var editing: ActivityPreset?

    var body: some View {
        Section {
            ForEach(ActivityPreset.all) { activity in
                let preset = model.markerPresets.preset(activity.id)
                Button { editing = preset } label: {
                    LabeledContent {
                        Text(preset.markers.map(Formats.markerButton).joined(separator: ", "))
                            .lineLimit(1)
                    } label: {
                        Label(preset.title, systemImage: preset.systemImage)
                    }
                }
                .tint(.primary)
                .accessibilityIdentifier("markers-\(activity.id)")
            }
        } header: {
            Text("Marker buttons")
        } footer: {
            Text("The buttons under a recording that mark a moment, per activity.")
        }
    }
}
