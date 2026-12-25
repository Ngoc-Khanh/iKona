import IKonaDomain

public struct ObserveIslandPullResult: Sendable {
    /// Each pull as it moves, ending with a released or cancelled one.
    public let pulls: AsyncStream<IslandPull>

    public init(pulls: AsyncStream<IslandPull>) {
        self.pulls = pulls
    }
}

/// Streams pulls on the open island, so the view can stretch with the hand and switch on release.
public protocol ObserveIslandPullUseCase: UseCase<Void, ObserveIslandPullResult> {}
