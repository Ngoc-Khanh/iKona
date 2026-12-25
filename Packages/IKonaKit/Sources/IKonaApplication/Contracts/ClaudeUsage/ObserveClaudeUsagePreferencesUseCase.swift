import IKonaDomain

public struct ObserveClaudeUsagePreferencesResult: Sendable {
    /// The current preferences first, then every change.
    public let preferences: AsyncStream<ClaudeUsagePreferences>

    public init(preferences: AsyncStream<ClaudeUsagePreferences>) {
        self.preferences = preferences
    }
}

/// Streams the Claude Usage preferences.
public protocol ObserveClaudeUsagePreferencesUseCase: UseCase<Void, ObserveClaudeUsagePreferencesResult> {}
