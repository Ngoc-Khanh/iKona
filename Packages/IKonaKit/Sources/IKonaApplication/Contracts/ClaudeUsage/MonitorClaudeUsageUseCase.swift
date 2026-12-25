import IKonaDomain

/// Follows Claude Code while the feature is enabled and keeps its usage on the island. Runs until
/// cancelled.
public protocol MonitorClaudeUsageUseCase: UseCase<Void, Void> {}
