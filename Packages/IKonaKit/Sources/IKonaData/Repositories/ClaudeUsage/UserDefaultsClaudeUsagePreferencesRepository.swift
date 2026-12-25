import Foundation
import IKonaDomain

/// Stores `ClaudeUsagePreferences` under `claudeUsage.preferences` and broadcasts every save.
public actor UserDefaultsClaudeUsagePreferencesRepository: ClaudeUsagePreferencesRepository {
    private static let key = "claudeUsage.preferences"

    private let defaults: UserDefaults
    private let mapper = ClaudeUsagePreferencesMapper()
    private var continuations: [Int: AsyncStream<ClaudeUsagePreferences>.Continuation] = [:]
    private var nextSubscriberID = 0

    internal var subscriberCount: Int { continuations.count }

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> ClaudeUsagePreferences {
        mapper.preferences(from: defaults.dictionary(forKey: Self.key))
    }

    public func save(_ preferences: ClaudeUsagePreferences) {
        defaults.set(mapper.dictionary(from: preferences), forKey: Self.key)
        for continuation in continuations.values {
            continuation.yield(preferences)
        }
    }

    public func changes() -> AsyncStream<ClaudeUsagePreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: ClaudeUsagePreferences.self)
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
