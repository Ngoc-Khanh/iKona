/// Stores the language chosen in Settings. Implemented in IKonaData.
public protocol AppLanguageRepository: Sendable {
    /// The chosen language, or `.system` when none is stored.
    func load() async -> AppLanguage
    /// Saves the choice; it takes effect at the next launch.
    func save(_ language: AppLanguage) async
}
