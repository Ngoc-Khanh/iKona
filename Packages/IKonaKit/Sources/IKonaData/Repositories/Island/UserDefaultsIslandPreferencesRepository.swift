import Foundation
import IKonaDomain

/// Stores `IslandPreferences` as one dictionary under `island.preferences` and broadcasts every save.
public actor UserDefaultsIslandPreferencesRepository: IslandPreferencesRepository {
    private static let key = "island.preferences"

    private let defaults: UserDefaults
    private let mapper = IslandPreferencesMapper()
    private var continuations: [Int: AsyncStream<IslandPreferences>.Continuation] = [:]
    private var nextSubscriberID = 0

    internal var subscriberCount: Int { continuations.count }

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> IslandPreferences {
        mapper.preferences(from: defaults.dictionary(forKey: Self.key))
    }

    public func save(_ preferences: IslandPreferences) {
        let dictionary = mapper.dictionary(from: preferences)
        defaults.set(dictionary, forKey: Self.key)
        let storedPreferences = mapper.preferences(from: dictionary)
        for continuation in continuations.values {
            continuation.yield(storedPreferences)
        }
    }

    public func changes() -> AsyncStream<IslandPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandPreferences.self)
        let subscriberID = nextSubscriberID
        nextSubscriberID += 1
        continuations[subscriberID] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(subscriberID) }
        }
        continuation.yield(load())
        return stream
    }

    private func removeSubscriber(_ subscriberID: Int) {
        continuations[subscriberID] = nil
    }
}
