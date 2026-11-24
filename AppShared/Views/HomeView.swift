import StrapLogCore
import SwiftUI

/// Record while idle, and nothing but what starting needs: live HR and the link to check the
/// strap, the activity (with a wake time for overnight presets), an optional name, Start, and
/// the summary of the recording that just stopped. Past recordings are the Recordings tab.
struct HomeView: View {
    let model: RecorderModel
    /// Opens the device sheet, from the status line under the heart rate.
    let showDevice: () -> Void
    @AppStorage(StartPreferences.activityKey) private var activity = ActivityPreset.other.id
    @AppStorage(StartPreferences.stopAtWakeKey) private var stopAtWake = StartPreferences.defaultStopAtWake
    @AppStorage(StartPreferences.wakeAtKey) private var wakeAt = StartPreferences.defaultWakeAt
    @State private var name = ""

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HeartRateTile(heartRate: model.heartRate, contact: model.contact)
                    Button(action: showDevice) {
                        Label(Formats.strapStatus(model.link, battery: model.battery), systemImage: model.link.heartSymbol)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("strapStatus")
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section {
                Picker("Activity", selection: $activity) {
                    ForEach(ActivityPreset.all) { preset in
                        Label(preset.title, systemImage: preset.systemImage).tag(preset.id)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("activityPicker")
                if ActivityPreset.named(activity).overnight {
                    Toggle("Stop at wake time", isOn: $stopAtWake)
                        .accessibilityIdentifier("stopAtWake")
                    if stopAtWake {
                        DatePicker("Wake at", selection: wakeTime, displayedComponents: .hourAndMinute)
                            .accessibilityIdentifier("wakeAt")
                    }
                }
                TextField("Name (optional)", text: $name)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("sessionName")
            }
            Section {
                Button {
                    let plan = StartPreferences.plan(stopAtWake: stopAtWake, wakeAt: wakeAt)
                    Task { await model.start(ActivityPreset.named(activity), name: name, plan: plan) }
                } label: {
                    Label("Start recording", systemImage: "record.circle")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("startButton")
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            if let finished = model.lastFinished {
                Section("Just recorded") {
                    NavigationLink(value: finished.id) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(finished.recording.name).font(.headline)
                            SessionSummaryCard(summary: finished.summary)
                        }
                    }
                    .accessibilityIdentifier("lastFinished")
                }
            }
        }
    }

    private var wakeTime: Binding<Date> {
        Binding(get: { Date(timeIntervalSinceReferenceDate: wakeAt) },
                set: { wakeAt = $0.timeIntervalSinceReferenceDate })
    }
}
