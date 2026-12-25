/// Reads the Claude limits from the system. Implemented in IKonaInfrastructure.
public protocol ClaudeUsageSource: Sendable {
    /// Throws `ClaudeUsageError`, or `CancellationError`.
    func currentUsage() async throws -> ClaudeUsage.Report
    /// The subscription's name, or `nil` when it cannot be told.
    func currentPlan() async -> String?
}
