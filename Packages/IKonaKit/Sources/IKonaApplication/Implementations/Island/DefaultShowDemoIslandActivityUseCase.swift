import IKonaDomain

public struct DefaultShowDemoIslandActivityUseCase: ShowDemoIslandActivityUseCase {
    public static let activityID = "demo"

    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let timeProvider: any TimeProvider

    public init(presentIslandActivityUseCase: any PresentIslandActivityUseCase, timeProvider: any TimeProvider) {
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.timeProvider = timeProvider
    }

    public func execute(_ command: Void) async throws {
        let activity = IslandActivity(
            id: Self.activityID,
            kind: .demo,
            priority: .normal,
            startedAt: timeProvider.now
        )
        try await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
    }
}
