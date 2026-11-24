import StrapLogCore
import SwiftUI

/// The Settings tab, the one place for everything that is set once: Apple Health (in an app
/// that writes to it), the pacer's switches, marker buttons, the sensor, where exports go, the
/// guide (in an app that has one) and the build.
struct SettingsScreen: View {
    let model: RecorderModel
    /// The app's guide; nil hides the row.
    var help: (() -> AnyView)?
    var training: TrainingRunner?
    @State private var showingHelp = false
    @State private var editingMarkers: ActivityPreset?
    private let info = Bundle.main.infoDictionary ?? [:]

    var body: some View {
        let display = BreathingSessionDisplay(model: model, trainingRuns: training?.isRunning == true,
                                              device: AppBrand.current.device)
        NavigationStack {
            Form {
                if model.healthAvailable { HealthSettingsSection(model: model) }
                Section {
                    PacerOptions(model: model, display: display)
                } header: {
                    Text("Breathing pacer")
                } footer: {
                    Text("The rate and the inhale-to-exhale ratio are on the Breathe tab.")
                }
                MarkerSettingsSection(model: model, editing: $editingMarkers)
                Section(AppBrand.current.deviceTitle) {
                    NavigationLink {
                        DeviceDetails(model: model)
                    } label: {
                        LabeledContent {
                            Text(Formats.strapStatus(model.link, battery: model.battery))
                        } label: {
                            Label(AppBrand.current.deviceTitle, systemImage: model.link.heartSymbol)
                        }
                    }
                    .accessibilityIdentifier("settingsDevice")
                }
                if let snapshot = model.lastSnapshot {
                    Section {
                        Text(Formats.exportLocation(snapshot))
                            .font(.footnote)
                            .accessibilityIdentifier("lastSnapshot")
                    } header: {
                        Text("Last export")
                    } footer: {
                        Text("Every recording is also saved as one file you own, in the Files app.")
                    }
                }
                if help != nil {
                    Section {
                        Button("Guide", systemImage: "book") { showingHelp = true }
                            .accessibilityIdentifier("helpButton")
                    }
                }
                Section("About") {
                    LabeledContent("Build", value: BuildStamp.full(info))
                        .accessibilityIdentifier("appBuild")
                    LabeledContent("Built", value: Formats.text(info["StrapLogBuiltAt"] as? String))
                }
            }
            .navigationTitle("Settings")
        }
        .sheet(isPresented: $showingHelp) { help?() }
        .sheet(item: $editingMarkers) { preset in
            MarkerPresetEditor(preset: preset, isEdited: model.markerPresets.isEdited(preset.id),
                               save: { labels in Task { await model.setMarkers(labels, for: preset) } },
                               reset: { Task { await model.resetMarkers(for: preset) } })
        }
    }
}
