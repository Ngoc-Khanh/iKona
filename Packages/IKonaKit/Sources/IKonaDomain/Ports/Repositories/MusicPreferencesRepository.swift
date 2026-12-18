/// Stores the music preferences. Implemented in IKonaData.
public protocol MusicPreferencesRepository: Sendable {
    /// The stored preferences, or `MusicPreferences.default` when nothing usable is stored.
    func load() async -> MusicPreferences
    func save(_ preferences: MusicPreferences) async
    /// The current preferences first, then every saved change. Each call returns a new stream.
    func changes() async -> AsyncStream<MusicPreferences>
}
