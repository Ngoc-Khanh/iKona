import IKonaDomain

/// In-memory preferences; `changes()` yields the current value, then every save.
public actor FakeIslandPreferencesRepository: IslandPreferencesRepository {
    public private(set) var preferences: IslandPreferences
    public private(set) var saveCount = 0
    private var continuations: [AsyncStream<IslandPreferences>.Continuation] = []

    public init(_ preferences: IslandPreferences = .default) {
        self.preferences = preferences
    }

    public func load() -> IslandPreferences {
        preferences
    }

    public func save(_ preferences: IslandPreferences) {
        self.preferences = preferences
        saveCount += 1
        continuations.forEach { $0.yield(preferences) }
    }

    public func changes() -> AsyncStream<IslandPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandPreferences.self)
        continuations.append(continuation)
        continuation.yield(preferences)
        return stream
    }
}
