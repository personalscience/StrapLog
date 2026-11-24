import Foundation
import Testing
@testable import StrapLogCore

/// `RemoteCommand` and `LiveStatus` as they cross WatchConnectivity.
@MainActor
@Suite("RemoteCommand")
struct RemoteCommandTests {
    let status = LiveStatus(name: "night", activity: "sleep", startedAtMs: 1_760_600_000_000, heartRate: 54,
                            contact: true, linked: true, alpha1: 1.12, rmssd: 48, battery: 80,
                            markers: ["awake", "lights_out"], markerCount: 1, lastMarkerLabel: "awake",
                            lastMarkerText: "awake", lastMarkerAtMs: 1_760_600_060_000)

    @Test("every command survives a round trip through a Watch message", arguments: [
        RemoteCommand.start(activity: "sleep"), .start(activity: "run", name: "tempo"), .stop, .mark("awake"),
        .mark("knee twinge"), .markNext,
    ])
    func commandRoundTrip(_ command: RemoteCommand) {
        #expect(WatchPayload.command(in: WatchPayload.message(for: command)) == command)
    }

    @Test("a message without a readable command is ignored")
    func junkMessage() {
        #expect(WatchPayload.command(in: [:]) == nil)
        #expect(WatchPayload.command(in: ["command": Data("{\"fly\":{}}".utf8)]) == nil)
    }

    @Test("status survives the application context; idle is a stamped, non-empty context")
    func statusRoundTrip() {
        #expect(WatchPayload.status(in: WatchPayload.context(for: status, sentAtMs: 1)) == status)
        let idle = WatchPayload.context(for: nil, sentAtMs: 1)
        #expect(!idle.isEmpty && WatchPayload.status(in: idle) == nil)
        #expect(WatchPayload.status(in: [:]) == nil)
        // A later idle context differs from an earlier one, so it is not dropped as a repeat.
        #expect(!NSDictionary(dictionary: idle).isEqual(to: WatchPayload.context(for: nil, sentAtMs: 2)))
    }

    @Test("the fan-out shows each status on every display")
    func fanOut() {
        let a = RecordingDisplay(), b = RecordingDisplay()
        LiveStatusFanOut([a, b]).show(status)
        LiveStatusFanOut([a, b]).show(nil)
        #expect(a.shown == [status, nil])
        #expect(b.shown == [status, nil])
    }
}
