import IKonaDomain

public struct ObserveIslandStateResult: Sendable {
    /// The current snapshot first, then every change.
    public let snapshots: AsyncStream<IslandSnapshot>

    public init(snapshots: AsyncStream<IslandSnapshot>) {
        self.snapshots = snapshots
    }
}

/// Streams the island's mode and displayed activity.
public protocol ObserveIslandStateUseCase: UseCase<Void, ObserveIslandStateResult> {}
