import IKonaDomain

public struct RefreshClaudeUsageCommand: Sendable, Equatable {
    public let trigger: ClaudeUsageRefreshPolicy.Trigger

    public init(trigger: ClaudeUsageRefreshPolicy.Trigger) {
        self.trigger = trigger
    }
}

/// Reads the Claude limits when a reading is due.
public protocol RefreshClaudeUsageUseCase: UseCase<RefreshClaudeUsageCommand, Void> {}
