import IKonaDomain

public struct DefaultObserveClaudeUsagePreferencesUseCase: ObserveClaudeUsagePreferencesUseCase {
    private let claudeUsagePreferencesRepository: any ClaudeUsagePreferencesRepository

    public init(claudeUsagePreferencesRepository: any ClaudeUsagePreferencesRepository) {
        self.claudeUsagePreferencesRepository = claudeUsagePreferencesRepository
    }

    public func execute(_ command: Void) async throws -> ObserveClaudeUsagePreferencesResult {
        ObserveClaudeUsagePreferencesResult(preferences: await claudeUsagePreferencesRepository.changes())
    }
}
