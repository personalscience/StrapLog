import StrapLogCore
import SwiftUI
import UIKit

/// The breathing session, full screen over everything while `RecorderModel.pacerScreenShown`
/// (straplog-ffr.2). No scrolling: the flower gives way to the panels below it
/// (`BreathingSessionDisplay.flower`), and the ECG strip and RSA trace shrink so the rest fits
/// inside the safe area. Top left, the slider opens the pacer's switches (`PacerOptionsSheet`)
/// over it. Top right, the wind button leaves it with the pacer still
/// running, and `?` opens `SessionHelpSheet` on the parts showing; top left during a Training
/// run, the step and time left, with Cancel. The screen stays awake while it is up.
struct BreathingSessionScreen: View {
    let model: RecorderModel
    var training: TrainingRunner?
    @State private var helpShown = false

    var body: some View {
        let trainingRuns = training?.isRunning == true
        let display = BreathingSessionDisplay(model: model, trainingRuns: trainingRuns, device: AppBrand.current.device)
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                if let training, trainingRuns {
                    trainingLine(training)
                } else {
                    Button("Pacer settings", systemImage: "slider.horizontal.3") { model.showPacerOptions(true) }
                        .labelStyle(.iconOnly)
                        .font(.title2)
                        .accessibilityIdentifier("sessionSettings")
                }
                Spacer()
                Button("What am I looking at?", systemImage: "questionmark") { helpShown = true }
                    .labelStyle(.iconOnly)
                    .symbolVariant(.circle)
                    .font(.title2)
                    .accessibilityIdentifier("sessionHelp")
                Button("Leave session", systemImage: "wind") { model.leavePacerSession() }
                    .labelStyle(.iconOnly)
                    .symbolVariant(.circle.fill)
                    .font(.title2)
                    .accessibilityIdentifier("sessionLeave")
            }
            Spacer(minLength: 0)
            if let pacer = display.pacer {
                BreathingPacerView(pacer: pacer, pulse: display.pulsesOnBeat ? model.ecg.pulse : nil,
                                   measured: display.followsBreath ? model.breath?.volume : nil,
                                   diameter: Self.diameter(display.flower))
            } else {
                Text("Get ready").font(.title3).foregroundStyle(.secondary)
                    .frame(height: Self.diameter(display.flower))
                    .accessibilityIdentifier("sessionGetReady")
            }
            if let caption = display.breathCaption {
                Text(caption).font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("breathCaption")
            }
            Text(display.heartRate).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                .accessibilityIdentifier("pacerHeartRate")
            FollowGauges(display: display, swing: Formats.rsaSwing(model.rsa?.fit))
            if display.showsECG {
                if let waiting = display.ecgWaiting {
                    Text(waiting).font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 110)
                        .accessibilityIdentifier("ecgWaiting")
                } else {
                    EcgStripView(trace: model.ecg, pacer: display.pacer)
                }
            }
            if display.showsRSA, let pacer = display.pacer {
                // Sized before the ECG strip, so the strip yields down to its minimum instead of
                // taking an equal share and pushing the column past the safe area (straplog-uoc).
                RSAPanel(reading: model.rsa, pacer: pacer, connected: model.link.isConnected)
                    .layoutPriority(1)
            }
            Spacer(minLength: 0)
            HStack {
                if let stopTitle = display.stopTitle {
                    Button(stopTitle, systemImage: "stop.fill") { Task { await model.endPacerSession() } }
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
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .padding()
        // Opaque on purpose: on device the cover once came up see-through, the Record tab drawn
        // under it (straplog-9na), so the screen paints its own background instead of relying on
        // the presentation's.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .sheet(isPresented: $helpShown) { SessionHelpSheet(entries: display.help) }
        .sheet(isPresented: .init(get: { model.pacerOptionsShown }, set: { model.showPacerOptions($0) })) {
            PacerOptionsSheet(model: model, display: display).presentationDetents([.medium, .large])
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func trainingLine(_ training: TrainingRunner) -> some View {
        HStack(spacing: 12) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(Formats.trainingSessionLine(training.step, secondsLeft: training.secondsLeft(
                    atMs: Int64(context.date.timeIntervalSince1970 * 1000))))
                    .font(.callout.monospacedDigit())
                    .accessibilityIdentifier("trainingStep")
            }
            Button("Cancel", role: .destructive) { training.cancel() }
                .accessibilityIdentifier("trainingCancel")
        }
    }

    private static func diameter(_ size: BreathingSessionDisplay.FlowerSize) -> CGFloat {
        switch size {
        case .full: 280
        case .compact: 190
        case .small: 130
        }
    }
}
