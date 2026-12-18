import IKonaDomain

public struct DefaultObserveIslandStateUseCase: ObserveIslandStateUseCase {
    private let islandStateStore: IslandStateStore

    public init(islandStateStore: IslandStateStore) {
        self.islandStateStore = islandStateStore
    }

    public func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        ObserveIslandStateResult(snapshots: await islandStateStore.snapshots())
    }
}
