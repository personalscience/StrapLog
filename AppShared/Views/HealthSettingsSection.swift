import StrapLogCore
import SwiftUI

/// Settings' Apple Health section, the one place the export is turned on: the switch, whether
/// Health allows the writing, and what is written.
struct HealthSettingsSection: View {
    let model: RecorderModel

    var body: some View {
        Section {
            Toggle("Save recordings to Apple Health", isOn: saveToHealth)
                .accessibilityIdentifier("saveToHealth")
                .task { await model.refreshHealthStatus() }
            if let status = Formats.healthStatus(on: model.healthOn, access: model.healthAccess,
                                                 pending: model.healthPendingCount) {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("healthStatus")
            }
        } header: {
            Text("Apple Health")
        } footer: {
            Text("Writes each recording's heart rate and, for sleep recordings, heart rate variability (SDNN) every 5 minutes. \(AppBrand.current.appName) never reads from Health.")
        }
    }

    private var saveToHealth: Binding<Bool> {
        Binding(get: { model.healthOn }, set: { on in Task { await model.setHealth(on) } })
    }
}
