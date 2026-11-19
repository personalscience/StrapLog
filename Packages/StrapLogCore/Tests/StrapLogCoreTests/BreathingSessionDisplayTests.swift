import Foundation
import Testing
@testable import StrapLogCore

/// straplog-ffr.1: what the pacer screen shows, decided in Core, and its remembered settings.
@MainActor
@Suite("BreathingSessionDisplay and pacer settings")
struct BreathingSessionDisplayTests {
    let clock = FakeClock()
    let defaults: UserDefaults
    let model: RecorderModel

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "BreathingSessionDisplayTests-\(UUID().uuidString)"))
        model = RecorderModel(database: try .inMemory(), exports: ExportFolder(local: try scratchDirectory()),
                              clock: clock, defaults: defaults)
    }

    private func display(training: Bool = false) -> BreathingSessionDisplay {
        BreathingSessionDisplay(model: model, trainingRuns: training, device: "strap")
    }

    @Test("idle: setup shows, nothing running, switch details name the device")
    func idle() {
        let d = display()
        #expect(d.showsSetup && d.pacer == nil && d.stopTitle == nil && !d.offersRecord)
        #expect(d.heartRate == "-- bpm")
        #expect(d.breathCaption == nil && d.ecgWaiting == nil && !d.showsRSA && d.flower == .full)
        #expect(d.breathGauge == nil && d.heartGauge == nil && d.verdict == nil)
        #expect(d.ecgDetail == "The strap's live ECG, with a pulse on each beat")
        #expect(d.breathDetail.contains("read by the strap"))
        #expect(!display(training: true).showsSetup)
    }

    @Test("running: Stop names the rate and Record is offered, unless Training owns the pacer or a recording is open")
    func running() async {
        await model.startPacer(breathsPerMinute: 6)
        let d = display()
        #expect(!d.showsSetup && d.pacer != nil)
        #expect(d.stopTitle == "Stop pacer (6.0/min)")
        #expect(d.offersRecord)
        let t = display(training: true)
        #expect(t.stopTitle == nil && !t.offersRecord)
        await model.start(name: "breathe")
        #expect(!display().offersRecord)
    }

    @Test("switches on with no sensor: waiting lines, compact flower with the RSA panel")
    func switchesOn() async {
        model.setBreath(true)
        model.setECG(true)
        model.setRSA(true)
        await model.startPacer(breathsPerMinute: 6)
        let d = display()
        #expect(d.breathCaption == "Your breath needs the strap connected")
        #expect(d.showsECG && d.ecgWaiting == "ECG needs the strap connected")
        #expect(d.showsRSA && d.flower == .small && d.pulsesOnBeat && d.followsBreath)
        #expect(d.breathGauge == "—" && d.heartGauge == "—" && d.verdict == nil, "no readings yet")
        #expect(d.breathGaugeCaption == "following the pacer (30%+)")
        #expect(d.heartGaugeCaption == "following your breath (60%+)")
        #expect(d.help.map(\.title).contains("Bars") && d.help.contains { $0.title == "ECG" })
    }

    @Test("the Use button hides once the pacer is at your resonance rate")
    func resonanceUse() {
        model.recordResonance(ResonanceResult(rate: 5.5, foundAtMs: 0, tzOffsetS: 0))
        #expect(display().resonance?.rate == 5.5 && display().offersUseResonance)
        model.setPacerRate(5.5)
        #expect(!display().offersUseResonance)
    }

    @Test("ratio and sound are remembered across a relaunch")
    func remembered() throws {
        #expect(model.pacerRatio == .default && !model.pacerSound)
        model.setPacerRatio(.oneTwo)
        model.setPacerSound(true)
        let relaunched = RecorderModel(database: try .inMemory(), exports: ExportFolder(local: try scratchDirectory()),
                                       clock: clock, defaults: defaults)
        #expect(relaunched.pacerRatio == .oneTwo && relaunched.pacerSound)
    }
}
