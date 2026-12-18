import IKonaDomain

public struct DefaultDismissIslandActivityUseCase: DismissIslandActivityUseCase {
    private let islandStateStore: IslandStateStore

    public init(islandStateStore: IslandStateStore) {
        self.islandStateStore = islandStateStore
    }

    public func execute(_ command: DismissIslandActivityCommand) async throws {
        await islandStateStore.dismiss(activityID: command.activityID, waitsForPointerExit: command.waitsForPointerExit)
    }
}
