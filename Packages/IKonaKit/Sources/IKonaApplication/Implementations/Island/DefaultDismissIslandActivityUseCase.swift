import IKonaDomain

public struct DefaultDismissIslandActivityUseCase: DismissIslandActivityUseCase {
    private let islandActivityRouter: any IslandActivityRouter

    public init(islandActivityRouter: any IslandActivityRouter) {
        self.islandActivityRouter = islandActivityRouter
    }

    public func execute(_ command: DismissIslandActivityCommand) async throws {
        await islandActivityRouter.dismiss(activityID: command.activityID, waitsForPointerExit: command.waitsForPointerExit)
    }
}
