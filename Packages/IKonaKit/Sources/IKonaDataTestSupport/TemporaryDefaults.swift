import Foundation

/// A `UserDefaults` suite unique to one test; `remove()` deletes it.
public struct TemporaryDefaults: @unchecked Sendable {
    public init() {}

    public let suiteName = "dev.ngockhanh.iKona.tests.\(UUID().uuidString)"

    public var defaults: UserDefaults {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            fatalError("Could not create the test defaults suite")
        }
        return defaults
    }

    /// The suite's own values, without the global domain.
    public var storedValues: [String: Any] {
        defaults.persistentDomain(forName: suiteName) ?? [:]
    }

    public func remove() {
        defaults.removePersistentDomain(forName: suiteName)
    }
}
