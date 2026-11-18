import StrapLogCore
import SwiftUI

/// The pacer screen while `pacer` runs: the flower (pulsing with Heartbeat on, showing the
/// measured breath with My breath on), the heart rate, and Stop and Record, which a running
/// Training run takes over (`BreathingSessionDisplay`).
struct PacerRunningView: View {
    let model: RecorderModel
    let pacer: BreathingPacer
    let display: BreathingSessionDisplay

    private static let diameter: CGFloat = 280
    /// With the RSA panel below, so flower, numbers and trace fit one screen.
    private static let smallDiameter: CGFloat = 170

    var body: some View {
        BreathingPacerView(pacer: pacer, pulse: display.pulsesOnBeat ? model.ecg.pulse : nil,
                           measured: display.followsBreath ? model.breath?.volume : nil,
                           diameter: display.compactFlower ? Self.smallDiameter : Self.diameter)
        if let caption = display.breathCaption {
            Text(caption)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("breathCaption")
        }
        Text(display.heartRate)
            .font(.callout.monospacedDigit())
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("pacerHeartRate")
        if let stopTitle = display.stopTitle {
            Button(stopTitle, systemImage: "stop.fill") {
                Task { await model.stopPacer() }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("pacerStop")
        }
        if display.offersRecord {
            Button("Record this session", systemImage: "record.circle") {
                Task { await model.start(.breathing, name: "") }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("pacerRecord")
        }
    }
}
