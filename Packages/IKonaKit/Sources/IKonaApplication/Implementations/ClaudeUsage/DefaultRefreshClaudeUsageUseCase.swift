import IKonaDomain

public struct DefaultRefreshClaudeUsageUseCase: RefreshClaudeUsageUseCase {
    private let store: ClaudeUsageStore
    private let claudeUsageSource: any ClaudeUsageSource
    private let refreshPolicy: ClaudeUsageRefreshPolicy
    private let timeProvider: any TimeProvider

    public init(
        store: ClaudeUsageStore,
        claudeUsageSource: any ClaudeUsageSource,
        refreshPolicy: ClaudeUsageRefreshPolicy,
        timeProvider: any TimeProvider
    ) {
        self.store = store
        self.claudeUsageSource = claudeUsageSource
        self.refreshPolicy = refreshPolicy
        self.timeProvider = timeProvider
    }

    /// A failed reading is recorded in the snapshot, not thrown.
    public func execute(_ command: RefreshClaudeUsageCommand) async throws {
        let now = timeProvider.now
        let policy = refreshPolicy
        let isStarted = await store.beginReading(at: now) {
            policy.isDue(lastAttempt: $0, lastActivity: $1, now: now, trigger: command.trigger)
        }
        guard isStarted else { return }
        do {
            async let plan = claudeUsageSource.currentPlan()
            let report = try await claudeUsageSource.currentUsage()
            let usage = ClaudeUsage(report: report, readAt: timeProvider.now, plan: await plan)
            await store.finishReading(.success(usage))
        } catch is CancellationError {
            await store.cancelReading()
            throw CancellationError()
        } catch {
            await store.finishReading(.failure(error as? ClaudeUsageError ?? .unreadableOutput))
        }
    }
}
