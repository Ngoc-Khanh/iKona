public struct DefaultDismissIslandAlertsUseCase: DismissIslandAlertsUseCase {
    private let islandActivityRouter: any IslandActivityRouter

    public init(islandActivityRouter: any IslandActivityRouter) { self.islandActivityRouter = islandActivityRouter }

    public func execute(_ command: Void) async throws {
        await islandActivityRouter.dismissAlerts()
    }
}
