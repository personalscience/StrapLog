import StrapLogCore
import SwiftUI

/// The sensor's link, identity and battery, the button to switch sensors, and while recording
/// how the beats are arriving. The body of `DeviceSheet`, and a page of Settings.
struct DeviceDetails: View {
    let model: RecorderModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let nowMs = Int64(context.date.timeIntervalSince1970 * 1000)
            List {
                Section {
                    LabeledContent("Link", value: Formats.link(model.link))
                    LabeledContent("Device ID", value: Formats.deviceId(model.link))
                        .accessibilityIdentifier("deviceId")
                    LabeledContent("Firmware", value: Formats.text(model.firmware))
                    LabeledContent("Serial", value: Formats.text(model.serialNumber))
                    LabeledContent("Battery", value: Formats.battery(model.battery))
                    LabeledContent("Contact", value: model.contact.map(Formats.contact) ?? "--")
                } footer: {
                    if let hint = Formats.strapHint(model.link) { Text(hint) }
                }
                Section {
                    Button("Use a Different \(AppBrand.current.deviceTitle)", role: .destructive) { model.forgetStrap() }
                        .disabled(model.isRecording)
                        .accessibilityIdentifier("forgetStrap")
                } footer: {
                    Text(Formats.switchStrapFooter(recording: model.isRecording))
                }
                if model.isRecording {
                    Section("Recording") {
                        LabeledContent("Beats") {
                            Text("\(model.beatCount)").accessibilityIdentifier("beatCount")
                        }
                        LabeledContent("Since last notification",
                                       value: model.lastHeardAtMs.map { Formats.gap(ms: nowMs - $0) } ?? "--")
                        LabeledContent("Longest gap", value: Formats.gap(ms: model.longestGapMs))
                    }
                }
            }
        }
        .navigationTitle(AppBrand.current.deviceTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}
