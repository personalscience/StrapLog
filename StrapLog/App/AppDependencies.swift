import Foundation
import StrapLogCore

/// Composition root: picks the database location, the heart source and the export folder.
/// The source is built at once (CoreBluetooth restoration needs its central manager before
/// `didFinishLaunching` returns); the database only opens when `openModel` is called, which
/// can fail before first unlock after a reboot and is retried by `Launcher`.
@MainActor
struct AppDependencies {
    let source: any HeartSource
    let openModel: @MainActor () throws -> RecorderModel
    let watch = WatchLink()
    /// Training mode's runner (the resonance finder), filled in by `openModel`.
    let training = TrainingSlot()

    init(options: LaunchOptions = LaunchOptions()) throws {
        let dbURL: URL
        // Documents/StrapLog is what Files shows under On My iPhone → StrapLog.
        let local = URL.documentsDirectory.appending(path: "StrapLog")
        let exports: ExportFolder
        var defaults = UserDefaults.standard
        if options.freshDatabase {
            // Edited marker bars would otherwise leak between UI test runs.
            let suite = "StrapLog.fresh"
            UserDefaults.standard.removePersistentDomain(forName: suite)
            defaults = UserDefaults(suiteName: suite) ?? .standard
            dbURL = FileManager.default.temporaryDirectory.appending(path: "StrapLog-\(UUID().uuidString)/live.sqlite")
            exports = ExportFolder(local: local)
        } else {
            dbURL = URL.applicationSupportDirectory.appending(path: "StrapLog/live.sqlite")
            // The container's Documents is Files → iCloud Drive → StrapLog (NSUbiquitousContainers).
            exports = ExportFolder(local: local, cloud: {
                FileManager.default.url(forUbiquityContainerIdentifier: nil)?.appending(path: "Documents")
            }, download: { file in
                // Returns at once; the file imports on a later foreground, once downloaded.
                try? FileManager.default.startDownloadingUbiquitousItem(at: file)
            })
        }
        let info = Bundle.main.infoDictionary ?? [:]
        let appVersion = "\(info["CFBundleShortVersionString"] as? String ?? "?") (\(info["CFBundleVersion"] as? String ?? "?"))"
        // UI tests run with a fresh database; the notification prompt would cover their taps.
        // The Live Activity also shows idle HR; the Watch and the alert see recordings only.
        let recordings = RecordingOnlyDisplay(LiveStatusFanOut(options.freshDatabase ? [watch] : [watch, LinkAlertNotifier()]))
        let displays: [any LiveStatusDisplay] = [LiveActivityDisplay(), recordings]
        openModel = { [defaults, training] in
            // One rig for the chimes and the training voice, so a run keeps one engine alive.
            let rig = AudioRig()
            let sounds = PacerSounds(rig: rig)
            let model = RecorderModel(database: try .live(at: dbURL), exports: exports, appVersion: appVersion,
                                      defaults: defaults, display: LiveStatusFanOut(displays), cues: sounds,
                                      health: HealthKitSink())
            training.runner = TrainingRunner(model: model, voice: SpokenTraining(rig: rig, sounds: sounds),
                                             device: AppBrand.current.device, scripts: [.resonance])
            return model
        }

        if let fixture = options.replayFixture {
            guard let url = Bundle.main.url(forResource: fixture, withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "\(fixture).json"])
            }
            source = try ReplayHeartSource.fixture(at: url, speed: options.replaySpeed)
        } else {
            source = PolarHeartSource()
        }
    }
}
