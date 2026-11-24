import StrapLogCore
import SwiftUI

/// `DeviceDetails` as a sheet, from the heart in Record's toolbar.
struct DeviceSheet: View {
    let model: RecorderModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DeviceDetails(model: model)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .accessibilityIdentifier("deviceDone")
                    }
                }
        }
    }
}
