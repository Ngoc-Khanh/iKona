import IKonaDomain

public struct ObserveIslandLayoutResult: Sendable {
    /// The current layout first, then every change.
    public let layouts: AsyncStream<IslandLayout>

    public init(layouts: AsyncStream<IslandLayout>) {
        self.layouts = layouts
    }
}

/// Streams the island's geometry on the screen it uses.
public protocol ObserveIslandLayoutUseCase: UseCase<Void, ObserveIslandLayoutResult> {}
