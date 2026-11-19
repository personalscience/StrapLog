import ActivityKit
import Foundation
import OSLog
import StrapLogCore

/// Shows `LiveStatus` as an ActivityKit Live Activity: Lock Screen, Dynamic Island, StandBy and
/// the Watch Smart Stack. macOS shows the iPhone's Live Activities in the Mac menu bar, so this
/// is also the Mac view, between recordings too (the idle status: HR and link).
///
/// ActivityKit only starts an activity from the foreground (or from a `LiveActivityIntent`), so
/// one activity is carried across a recording's start and stop: each new recording (or idle
/// spell) asks for a fresh activity, and when that is refused it takes over the running one.
/// A refused start with nothing running is retried with the next status, so it appears once
/// the app is opened; the same retry replaces an activity the system ended at its 8 h limit.
/// An idle activity whose strap has gone ends `LiveStatus.idleUnlinkedGraceMs` later.
@MainActor
final class LiveActivityDisplay: LiveStatusDisplay {
    private var activity: Activity<LiveRecordingAttributes>?
    /// Updates run in order, one at a time.
    private var queue: Task<Void, Never>?
    /// Ends an idle activity whose strap has not come back; cancelled by any newer status.
    private var graceEnd: Task<Void, Never>?
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "app", category: "LiveActivity")

    func show(_ status: LiveStatus?) {
        let previous = queue
        queue = Task { [weak self] in
            await previous?.value
            await self?.apply(status)
        }
        // The grace runs from the first status without a strap, not the latest.
        if let status, !status.mayStartActivity {
            if graceEnd == nil { scheduleGraceEnd() }
        } else {
            graceEnd?.cancel()
            graceEnd = nil
        }
    }

    private func scheduleGraceEnd() {
        graceEnd = Task { [weak self] in
            // ContinuousClock: time asleep counts, so a resumed app ends an overdue activity at once.
            try? await Task.sleep(for: .milliseconds(LiveStatus.idleUnlinkedGraceMs))
            guard !Task.isCancelled, let self else { return }
            let previous = queue
            queue = Task { [weak self] in
                await previous?.value
                await self?.endAll()
            }
        }
    }

    private func apply(_ status: LiveStatus?) async {
        guard let status else { return await endAll() }
        let content = ActivityContent(state: status,
                                      staleDate: Date().addingTimeInterval(Double(LiveStatus.staleAfterMs) / 1000))
        if let current = running(for: status) {
            await current.update(content)
            return
        }
        let previous = running()
        if !status.mayStartActivity || !start(status, content) {
            // No new activity: carry on in the one already shown, if any.
            activity = previous
            await previous?.update(content)
            return
        }
        for other in Activity<LiveRecordingAttributes>.activities where other.id != activity?.id {
            await other.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// Whether ActivityKit started a new activity for `status`.
    private func start(_ status: LiveStatus, _ content: ActivityContent<LiveStatus>) -> Bool {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
        do {
            activity = try Activity.request(attributes: LiveRecordingAttributes(startedAtMs: status.startedAtMs),
                                            content: content)
            return true
        } catch {
            log.info("Live Activity not started: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    /// The running activity started for `status`'s recording (or idle spell), adopting one
    /// left by an earlier launch.
    private func running(for status: LiveStatus) -> Activity<LiveRecordingAttributes>? {
        let match = running().flatMap { $0.attributes.startedAtMs == status.startedAtMs ? $0 : nil }
            ?? Activity<LiveRecordingAttributes>.activities.first {
                $0.attributes.startedAtMs == status.startedAtMs && $0.activityState == .active
            }
        if let match { activity = match }
        return match
    }

    /// Any running activity, ours first.
    private func running() -> Activity<LiveRecordingAttributes>? {
        ([activity].compactMap { $0 } + Activity<LiveRecordingAttributes>.activities)
            .first { $0.activityState == .active }
    }

    private func endAll() async {
        for running in Activity<LiveRecordingAttributes>.activities {
            await running.end(nil, dismissalPolicy: .immediate)
        }
        activity = nil
    }
}
