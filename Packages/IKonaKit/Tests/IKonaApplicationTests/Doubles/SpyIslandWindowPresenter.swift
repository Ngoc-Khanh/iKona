import IKonaDomain

/// Records applied modes and selected displays as streams and serves layouts the test sends.
final class SpyIslandWindowPresenter: IslandWindowPresenter {
    let appliedModes: AsyncStream<IslandMode>
    let monitorRevisions: AsyncStream<UInt64>
    let selectedDisplays: AsyncStream<IslandDisplay>
    private let monitorRevisionsContinuation: AsyncStream<UInt64>.Continuation
    private let appliedModesContinuation: AsyncStream<IslandMode>.Continuation
    private let selectedDisplaysContinuation: AsyncStream<IslandDisplay>.Continuation
    private let layoutStream: AsyncStream<IslandLayout>
    private let layoutContinuation: AsyncStream<IslandLayout>.Continuation

    init() {
        (monitorRevisions, monitorRevisionsContinuation) = AsyncStream.makeStream(of: UInt64.self)
        (appliedModes, appliedModesContinuation) = AsyncStream.makeStream(of: IslandMode.self)
        (selectedDisplays, selectedDisplaysContinuation) = AsyncStream.makeStream(of: IslandDisplay.self)
        (layoutStream, layoutContinuation) = AsyncStream.makeStream(of: IslandLayout.self)
    }

    func apply(_ mode: IslandMode, monitorPresentationRevision: UInt64, isExpandedMonitor: Bool) async {
        monitorRevisionsContinuation.yield(monitorPresentationRevision)
        appliedModesContinuation.yield(mode)
    }

    func select(_ display: IslandDisplay) async {
        selectedDisplaysContinuation.yield(display)
    }

    func displayID(for display: IslandDisplay) async -> ConnectedDisplay.ID? { nil }

    func layouts() async -> AsyncStream<IslandLayout> {
        layoutStream
    }

    func send(_ layout: IslandLayout) {
        layoutContinuation.yield(layout)
    }
}
