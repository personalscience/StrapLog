import Foundation
import GRDB
import Testing
@testable import StrapLogCore

@MainActor
@Suite("RecorderModel Apple Health export")
struct RecorderModelHealthTests {
    let database: StrapLogDatabase
    let clock = FakeClock()
    let dir: URL
    let defaults: UserDefaults
    let sink = HealthSinkSpy()
    let model: RecorderModel

    init() throws {
        database = try .inMemory()
        dir = try scratchDirectory()
        let suite = "RecorderModelHealthTests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        model = RecorderModel(database: database, exports: ExportFolder(local: dir), clock: clock,
                              defaults: defaults, health: sink)
    }

    func play(_ script: [FakeHeartSource.Step]) async {
        await model.consume(FakeHeartSource(clock: clock, script: script))
    }

    /// Records three beats under `name` and leaves the recording running.
    func record(_ name: String) async {
        await model.start(name: name)
        await play([.wait(ms: 1000), hr([1024]), .wait(ms: 1000), hr([1024]), .wait(ms: 1000), hr([1024])])
    }

    @Test("off by default: nothing is written, and there is no export without a sink")
    func offByDefault() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(model.healthAvailable && !model.healthOn)
        await record("a")
        await model.stop()
        #expect(await sink.saved.isEmpty)
        #expect(await sink.authorizations == 0)

        let plain = RecorderModel(database: try .inMemory(), exports: ExportFolder(local: dir), clock: clock, defaults: defaults)
        await plain.setHealth(true)
        #expect(!plain.healthAvailable && !plain.healthOn)
    }

    @Test("turning it on asks for access and is remembered; a refusal leaves it off")
    func toggle() async throws {
        await sink.fail()
        await model.setHealth(true)
        #expect(!model.healthOn)
        #expect(model.errorMessage?.hasPrefix("Apple Health:") == true)
        model.dismissError()

        await sink.fail(false)
        await model.setHealth(true)
        #expect(model.healthOn && model.errorMessage == nil)
        #expect(await sink.authorizations == 1)
        let relaunched = RecorderModel(database: database, exports: ExportFolder(local: dir), clock: clock,
                                       defaults: defaults, health: sink)
        #expect(relaunched.healthOn)

        await model.setHealth(false)
        #expect(!model.healthOn && !defaults.bool(forKey: HealthPreferences.enabledKey))
        #expect(await sink.authorizations == 1, "turning it off asks nothing")
    }

    @Test("Stop and Stop-and-share each write the recording once")
    func savedOnStop() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await record("a")
        await model.stop()
        clock.advance(byMs: 60_000)
        await record("b")
        await model.stop(.share)
        let saved = await sink.saved
        #expect(saved.count == 2)
        #expect(saved[0].heartRates.count == 3)
        #expect(saved[0].beats.count == 4, "the first onset and three ends")
        #expect(saved[0].key != saved[1].key)
        #expect(model.errorMessage == nil)
    }

    @Test("Stop and delete writes nothing")
    func discard() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await record("oops")
        await model.stop(.discard)
        #expect(await sink.saved.isEmpty)
        #expect(model.errorMessage == nil)
    }

    @Test("an overnight recording that stops itself is written too")
    func autoStop() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await model.start(.sleep, name: "night", plan: OvernightPlan(wakeAtMs: clock.nowMs() + 90_000))
        await play([.wait(ms: 90_000), hr([1024]), .wait(ms: OvernightPlan.restingMs), hr([1024]), .wait(ms: 1000), hr([1024])])
        #expect(!model.isRecording)
        #expect(await sink.saved.count == 1)
    }

    @Test("a relaunch that closes a stale recording writes nothing")
    func staleClose() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await record("stale")
        clock.advance(byMs: 48 * 3_600_000)
        let relaunched = RecorderModel(database: database, exports: ExportFolder(local: dir), clock: clock,
                                       defaults: defaults, health: sink)
        await relaunched.launch()
        #expect(await sink.saved.isEmpty)
    }

    @Test("deleting a recording removes it from Apple Health, even with the export since turned off")
    func delete() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await record("a")
        await model.stop()
        let key = try #require(await sink.saved.first?.key)
        await model.setHealth(false)
        await model.delete(try #require(model.recordings.first))
        #expect(await sink.removed == [key])

        // With the export off a failed removal is silent.
        clock.advance(byMs: 60_000)
        await record("b")
        await model.stop()
        await sink.fail()
        await model.delete(try #require(model.recordings.first))
        #expect(model.errorMessage == nil)
        #expect(model.recordings.isEmpty)
    }

    @Test("a failed write is reported and the recording is kept")
    func failedSave() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await record("a")
        await sink.fail()
        await model.stop()
        #expect(model.errorMessage?.hasPrefix("Apple Health:") == true)
        #expect(model.recordings.count == 1)
        #expect(FileManager.default.fileExists(atPath: try #require(model.lastSnapshot).path))
    }

    @Test("a write that fails in the background (Watch stop, phone locked) is kept and retried")
    func pendingRetried() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await model.appPhase(.background)
        await record("strength")
        await sink.fail()
        _ = await model.run(.stop)
        #expect(await sink.saved.isEmpty)
        #expect(model.errorMessage == nil, "no one to tell in the background")
        #expect(HealthPending(defaults: defaults).ids.count == 1)

        // Still locked: stays pending.
        await model.sendPendingToHealth()
        #expect(HealthPending(defaults: defaults).ids.count == 1)

        // Unlocked, in a later process.
        await sink.fail(false)
        let relaunched = RecorderModel(database: database, exports: ExportFolder(local: dir), clock: clock,
                                       defaults: defaults, health: sink)
        await relaunched.appPhase(.foreground)
        #expect(await sink.saved.count == 1)
        #expect(HealthPending(defaults: defaults).ids.isEmpty)
        await relaunched.sendPendingToHealth()
        #expect(await sink.saved.count == 1, "written once")
    }

    @Test("a pending recording goes out with the next save, and a deleted one is dropped")
    func pendingWithNextSave() async throws {
        defer { try? FileManager.default.removeItem(at: dir) }
        await model.setHealth(true)
        await record("a")
        await sink.fail()
        await model.stop()
        #expect(model.errorMessage != nil)
        await sink.fail(false)
        clock.advance(byMs: 60_000)
        await record("b")
        await model.stop()
        #expect(await sink.saved.map(\.key).count == 2)
        #expect(model.errorMessage == nil, "the stale failure is cleared")

        clock.advance(byMs: 60_000)
        await record("c")
        await sink.fail()
        await model.stop()
        #expect(HealthPending(defaults: defaults).ids.count == 1)
        await model.delete(try #require(model.recordings.first { $0.name == "c" }))
        #expect(HealthPending(defaults: defaults).ids.isEmpty)
    }

    @Test("status for Settings: not asked, then allowed once turned on; a refusal reads denied and leaves it off")
    func status() async {
        await model.refreshHealthStatus()
        #expect(model.healthAccess == .notAsked && model.healthPendingCount == 0)
        await model.setHealth(true)
        #expect(model.healthOn && model.healthAccess == .allowed)
        await model.setHealth(false)
        await sink.fail()
        await model.setHealth(true)
        #expect(!model.healthOn && model.healthAccess == .denied)
    }
}
