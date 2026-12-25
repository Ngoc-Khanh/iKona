import IKonaDomain

/// Keeps an island on the display `resolve` gives for the choice, and streams its layout, current one first.
public actor FakeIslandWindowPresenter: IslandWindowPresenter {
    private var resolve: @Sendable (IslandDisplay) -> ConnectedDisplay.ID?
    private var displayID: ConnectedDisplay.ID?
    private var continuations: [AsyncStream<IslandLayout>.Continuation] = []

    public init(on displayID: ConnectedDisplay.ID?, resolve: @escaping @Sendable (IslandDisplay) -> ConnectedDisplay.ID?) {
        self.displayID = displayID
        self.resolve = resolve
    }

    public func apply(_ mode: IslandMode, monitorPresentationRevision: UInt64, isExpandedMonitor: Bool) async {}

    public func select(_ display: IslandDisplay) async { move(to: resolve(display)) }

    public func displayID(for display: IslandDisplay) async -> ConnectedDisplay.ID? { resolve(display) }

    /// The system moves the island, as when displays come and go; every choice now leads there.
    public func follow(_ displayID: ConnectedDisplay.ID) {
        resolve = { _ in displayID }
        move(to: displayID)
    }

    private func move(to displayID: ConnectedDisplay.ID?) {
        guard displayID != self.displayID else { return }
        self.displayID = displayID
        continuations.forEach { $0.yield(layout) }
    }

    public func layouts() async -> AsyncStream<IslandLayout> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandLayout.self)
        continuations.append(continuation)
        continuation.yield(layout)
        return stream
    }

    private var layout: IslandLayout {
        IslandLayout(compactSize: IslandSize(width: 200, height: 32), expandedSize: IslandSize(width: 420, height: 180),
                     notchWidth: 0, displayID: displayID)
    }
}
