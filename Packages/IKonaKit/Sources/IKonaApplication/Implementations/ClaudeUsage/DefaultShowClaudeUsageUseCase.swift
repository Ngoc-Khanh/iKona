import IKonaDomain

public struct DefaultShowClaudeUsageUseCase: ShowClaudeUsageUseCase {
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase
    private let timeProvider: any TimeProvider

    public init(
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase,
        timeProvider: any TimeProvider
    ) {
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.refreshClaudeUsageUseCase = refreshClaudeUsageUseCase
        self.timeProvider = timeProvider
    }

    public func execute(_ command: Void) async throws {
        let activity = IslandActivity(
            id: ClaudeUsageActivityID.manual,
            kind: .claudeUsage,
            priority: .normal,
            startedAt: timeProvider.now,
            holdsSideHover: true
        )
        try await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
        try await refreshClaudeUsageUseCase.execute(RefreshClaudeUsageCommand(trigger: .viewing))
    }
}
