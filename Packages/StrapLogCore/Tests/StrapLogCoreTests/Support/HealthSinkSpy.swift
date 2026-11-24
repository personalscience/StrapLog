@testable import StrapLogCore

/// A `HealthSink` that keeps what it was sent, and can be told to fail.
actor HealthSinkSpy: HealthSink {
    struct Refused: Error {}

    private(set) var authorizations = 0
    private(set) var saved: [HealthExport] = []
    private(set) var removed: [String] = []
    private var failing = false

    func fail(_ failing: Bool = true) { self.failing = failing }

    func authorize() async throws {
        if failing { throw Refused() }
        authorizations += 1
    }

    func access() async -> HealthAccess {
        failing ? .denied : (authorizations > 0 ? .allowed : .notAsked)
    }

    func save(_ export: HealthExport) async throws {
        if failing { throw Refused() }
        saved.append(export)
    }

    func remove(key: String) async throws {
        if failing { throw Refused() }
        removed.append(key)
    }
}
