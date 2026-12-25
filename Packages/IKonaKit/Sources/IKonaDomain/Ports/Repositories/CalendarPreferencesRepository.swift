public protocol CalendarPreferencesRepository: Sendable {
    func load() async -> CalendarPreferences
    func save(_ preferences: CalendarPreferences) async
    /// The current preferences first, then every saved value.
    func changes() async -> AsyncStream<CalendarPreferences>
}
