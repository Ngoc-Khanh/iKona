import IKonaDomain

/// In-memory preferences; `changes()` yields the current value, then every save.
actor FakeIslandPreferencesRepository: IslandPreferencesRepository {
    private(set) var preferences: IslandPreferences
    private(set) var saveCount = 0
    private var continuations: [AsyncStream<IslandPreferences>.Continuation] = []

    init(_ preferences: IslandPreferences = .default) {
        self.preferences = preferences
    }

    func load() -> IslandPreferences {
        preferences
    }

    func save(_ preferences: IslandPreferences) {
        self.preferences = preferences
        saveCount += 1
        continuations.forEach { $0.yield(preferences) }
    }

    func changes() -> AsyncStream<IslandPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandPreferences.self)
        continuations.append(continuation)
        continuation.yield(preferences)
        return stream
    }
}
