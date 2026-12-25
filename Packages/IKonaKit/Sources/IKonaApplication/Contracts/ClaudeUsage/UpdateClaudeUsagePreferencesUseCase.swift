import IKonaDomain

public struct UpdateClaudeUsagePreferencesCommand: Sendable, Equatable {
    public let preferences: ClaudeUsagePreferences

    public init(preferences: ClaudeUsagePreferences) {
        self.preferences = preferences
    }
}

/// Saves the Claude Usage preferences; disabling also clears the island.
public protocol UpdateClaudeUsagePreferencesUseCase: UseCase<UpdateClaudeUsagePreferencesCommand, Void> {}
