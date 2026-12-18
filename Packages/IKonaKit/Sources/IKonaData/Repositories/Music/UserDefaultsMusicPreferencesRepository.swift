import Foundation
import IKonaDomain

/// Stores `MusicPreferences` as one dictionary under `music.preferences` and broadcasts every save.
public actor UserDefaultsMusicPreferencesRepository: MusicPreferencesRepository {
    private static let key = "music.preferences"

    private let defaults: UserDefaults
    private let mapper = MusicPreferencesMapper()
    private var continuations: [Int: AsyncStream<MusicPreferences>.Continuation] = [:]
    private var nextSubscriberID = 0

    internal var subscriberCount: Int { continuations.count }

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> MusicPreferences {
        mapper.preferences(from: defaults.dictionary(forKey: Self.key))
    }

    public func save(_ preferences: MusicPreferences) {
        let dictionary = mapper.dictionary(from: preferences)
        defaults.set(dictionary, forKey: Self.key)
        let storedPreferences = mapper.preferences(from: dictionary)
        for continuation in continuations.values {
            continuation.yield(storedPreferences)
        }
    }

    public func changes() -> AsyncStream<MusicPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: MusicPreferences.self)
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
