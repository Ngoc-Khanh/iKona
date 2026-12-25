import IKonaDomain

public struct DefaultPresentIslandActivityUseCase: PresentIslandActivityUseCase {
    private let islandActivityRouter: any IslandActivityRouter

    public init(islandActivityRouter: any IslandActivityRouter) {
        self.islandActivityRouter = islandActivityRouter
    }

    public func execute(_ command: PresentIslandActivityCommand) async throws {
        await islandActivityRouter.present(command.activity)
    }
}
