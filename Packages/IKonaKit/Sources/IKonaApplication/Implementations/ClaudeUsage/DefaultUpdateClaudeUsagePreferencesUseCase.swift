import IKonaDomain

public struct DefaultUpdateClaudeUsagePreferencesUseCase: UpdateClaudeUsagePreferencesUseCase {
    private let claudeUsagePreferencesRepository: any ClaudeUsagePreferencesRepository
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        claudeUsagePreferencesRepository: any ClaudeUsagePreferencesRepository,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.claudeUsagePreferencesRepository = claudeUsagePreferencesRepository
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    public func execute(_ command: UpdateClaudeUsagePreferencesCommand) async throws {
        await claudeUsagePreferencesRepository.save(command.preferences)
        guard !command.preferences.isEnabled else { return }
        for id in ClaudeUsageActivityID.all {
            try await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: id))
        }
    }
}
