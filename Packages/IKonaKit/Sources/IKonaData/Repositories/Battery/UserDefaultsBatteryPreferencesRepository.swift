import Foundation
import IKonaDomain

public actor UserDefaultsBatteryPreferencesRepository: BatteryPreferencesRepository {
    private static let key = "battery.preferences"
    private let defaults: UserDefaults
    private let mapper = BatteryPreferencesMapper()
    private var continuations: [Int: AsyncStream<BatteryPreferences>.Continuation] = [:]
    private var nextID = 0

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> BatteryPreferences {
        mapper.preferences(from: defaults.dictionary(forKey: Self.key))
    }

    public func save(_ preferences: BatteryPreferences) {
        let value = mapper.preferences(from: mapper.dictionary(from: preferences))
        defaults.set(mapper.dictionary(from: value), forKey: Self.key)
        continuations.values.forEach { $0.yield(value) }
    }

    public func changes() -> AsyncStream<BatteryPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: BatteryPreferences.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { await self?.remove(id) } }
        continuation.yield(load())
        return stream
    }

    private func remove(_ id: Int) {
        continuations[id] = nil
    }
}
