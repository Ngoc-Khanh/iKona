/// Stores the Claude Usage preferences. Implemented in IKonaData.
public protocol ClaudeUsagePreferencesRepository: Sendable {
    func load() async -> ClaudeUsagePreferences
    func save(_ preferences: ClaudeUsagePreferences) async
    /// The current preferences first, then every saved change. Each call returns a new stream.
    func changes() async -> AsyncStream<ClaudeUsagePreferences>
}
