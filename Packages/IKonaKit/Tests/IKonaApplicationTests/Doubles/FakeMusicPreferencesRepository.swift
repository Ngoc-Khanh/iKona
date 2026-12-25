import IKonaDomain

/// In-memory preferences; `changes()` yields the current value, then every save.
actor FakeMusicPreferencesRepository: MusicPreferencesRepository {
    private(set) var preferences: MusicPreferences
    private var continuations: [AsyncStream<MusicPreferences>.Continuation] = []

    init(_ preferences: MusicPreferences = .default) {
        self.preferences = preferences
    }

    func load() -> MusicPreferences {
        preferences
    }

    func save(_ preferences: MusicPreferences) {
        self.preferences = preferences
        continuations.forEach { $0.yield(preferences) }
    }

    func changes() -> AsyncStream<MusicPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: MusicPreferences.self)
        continuations.append(continuation)
        continuation.yield(preferences)
        return stream
    }
}
