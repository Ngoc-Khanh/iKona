import IKonaDomain

public struct DefaultExpandIslandUseCase: ExpandIslandUseCase {
    private let islandStateStore: IslandStateStore

    public init(islandStateStore: IslandStateStore) {
        self.islandStateStore = islandStateStore
    }

    public func execute(_ command: ExpandIslandCommand) async throws {
        await islandStateStore.expand(
            trigger: command.trigger,
            expectedHoverRevision: command.expectedHoverRevision,
            expectedActivityID: command.expectedActivityID
        )
    }
}
