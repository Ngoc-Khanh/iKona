import IKonaDomain

public struct DefaultOpenMonitorUseCase: OpenMonitorUseCase {
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let timeProvider: any TimeProvider

    public init(presentIslandActivityUseCase: any PresentIslandActivityUseCase, timeProvider: any TimeProvider) {
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.timeProvider = timeProvider
    }

    public func execute(_ command: Void) async throws {
        let activity = IslandActivity(id: MonitorIslandActivity.id, kind: .monitor, priority: .normal,
                                      startedAt: timeProvider.now, prefersInteractivePreview: true)
        try await presentIslandActivityUseCase.execute(.init(activity: activity))
    }
}
