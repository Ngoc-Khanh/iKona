import Foundation
import IKonaDomain

public actor UserDefaultsLockScreenPreferencesRepository: LockScreenPreferencesRepository {
    private static let key = "lockScreen.preferences"
    private let defaults: UserDefaults
    private let mapper = LockScreenPreferencesMapper()
    private var continuations: [Int: AsyncStream<LockScreenPreferences>.Continuation] = [:]
    private var nextID = 0

    public init(defaults: UserDefaults) { self.defaults = defaults }

    public func load() -> LockScreenPreferences {
        mapper.preferences(from: defaults.dictionary(forKey: Self.key))
    }

    public func save(_ preferences: LockScreenPreferences) {
        defaults.set(mapper.dictionary(from: preferences), forKey: Self.key)
        continuations.values.forEach { $0.yield(preferences) }
    }

    public func changes() -> AsyncStream<LockScreenPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: LockScreenPreferences.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { await self?.remove(id) } }
        continuation.yield(load())
        return stream
    }

    private func remove(_ id: Int) { continuations[id] = nil }
}
