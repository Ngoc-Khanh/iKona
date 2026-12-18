public protocol LockScreenPreferencesRepository: Sendable {
    func load() async -> LockScreenPreferences
    func save(_ preferences: LockScreenPreferences) async
    /// The current preferences first, then every save. Each call returns a new stream.
    func changes() async -> AsyncStream<LockScreenPreferences>
}
