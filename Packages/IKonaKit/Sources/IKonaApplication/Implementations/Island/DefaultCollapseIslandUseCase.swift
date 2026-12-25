import IKonaDomain

public struct DefaultCollapseIslandUseCase: CollapseIslandUseCase {
    private let islandStateStore: IslandStateStore

    public init(islandStateStore: IslandStateStore) {
        self.islandStateStore = islandStateStore
    }

    public func execute(_ command: Void) async throws {
        await islandStateStore.collapse()
    }
}
