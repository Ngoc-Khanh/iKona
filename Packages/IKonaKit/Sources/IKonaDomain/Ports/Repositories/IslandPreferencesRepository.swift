/// Stores the island preferences. Implemented in IKonaData.
public protocol IslandPreferencesRepository: Sendable {
    /// The stored preferences, or `IslandPreferences.default` when nothing usable is stored.
    func load() async -> IslandPreferences
    func save(_ preferences: IslandPreferences) async
    /// The current preferences first, then every saved change. Each call returns a new stream.
    func changes() async -> AsyncStream<IslandPreferences>
}
