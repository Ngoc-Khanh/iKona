import IKonaDomain

public struct ObserveIslandHoverResult: Sendable {
    /// The region of the visible island under the pointer, or `nil` outside it: the current value
    /// first, then every change.
    public let regions: AsyncStream<IslandHoverRegion?>

    public init(regions: AsyncStream<IslandHoverRegion?>) {
        self.regions = regions
    }
}

/// Streams where the pointer is over the island, so the view and its content can react before it
/// expands.
public protocol ObserveIslandHoverUseCase: UseCase<Void, ObserveIslandHoverResult> {}
