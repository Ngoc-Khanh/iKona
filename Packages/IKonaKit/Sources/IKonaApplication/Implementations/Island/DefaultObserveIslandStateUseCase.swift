import IKonaDomain

public struct DefaultObserveIslandStateUseCase: ObserveIslandStateUseCase {
    private let snapshots: @Sendable () async -> AsyncStream<IslandSnapshot>

    /// The state of one island.
    public init(islandStateStore: IslandStateStore) {
        snapshots = { await islandStateStore.snapshots() }
    }

    /// The state of the island that shows activities of `kind`, for a feature that follows its own.
    public init(islandActivityRouter: any IslandActivityRouter, showing kind: IslandActivityKind) {
        snapshots = { await islandActivityRouter.snapshots(showing: kind) }
    }

    public func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        ObserveIslandStateResult(snapshots: await snapshots())
    }
}
