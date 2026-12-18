import IKonaDomain

public struct DefaultPresentIslandActivityUseCase: PresentIslandActivityUseCase {
    private let islandStateStore: IslandStateStore

    public init(islandStateStore: IslandStateStore) {
        self.islandStateStore = islandStateStore
    }

    public func execute(_ command: PresentIslandActivityCommand) async throws {
        await islandStateStore.present(command.activity)
    }
}
