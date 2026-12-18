public protocol BatteryPreferencesRepository: Sendable {
    func load() async -> BatteryPreferences
    func save(_ preferences: BatteryPreferences) async
    /// The current preferences first, then every saved value.
    func changes() async -> AsyncStream<BatteryPreferences>
}
