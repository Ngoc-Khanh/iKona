import IKonaDomain

public struct ObserveClaudeUsageResult: Sendable {
    /// The current snapshot first, then every change.
    public let snapshots: AsyncStream<ClaudeUsageSnapshot>

    public init(snapshots: AsyncStream<ClaudeUsageSnapshot>) {
        self.snapshots = snapshots
    }
}

/// Streams the Claude limits.
public protocol ObserveClaudeUsageUseCase: UseCase<Void, ObserveClaudeUsageResult> {}
