import Foundation

/// Recordings kept but not yet written to Apple Health, remembered in `UserDefaults` so a
/// write that failed in the background (a Watch stop with the phone locked keeps HealthKit's
/// store closed) is tried again later. Holds recording ids, oldest first.
struct HealthPending {
    static let key = "healthPending"

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    var ids: [Int64] {
        (defaults.array(forKey: Self.key) ?? []).compactMap { ($0 as? NSNumber)?.int64Value }
    }

    func add(_ id: Int64) {
        let ids = ids
        guard !ids.contains(id) else { return }
        store(ids + [id])
    }

    func remove(_ id: Int64) {
        let ids = ids
        guard ids.contains(id) else { return }
        store(ids.filter { $0 != id })
    }

    private func store(_ ids: [Int64]) {
        if ids.isEmpty { defaults.removeObject(forKey: Self.key) } else { defaults.set(ids, forKey: Self.key) }
    }
}
