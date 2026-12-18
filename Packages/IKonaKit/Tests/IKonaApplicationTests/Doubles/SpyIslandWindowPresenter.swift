import IKonaDomain

/// Records applied modes and selected displays as streams and serves layouts the test sends.
final class SpyIslandWindowPresenter: IslandWindowPresenter {
    let appliedModes: AsyncStream<IslandMode>
    let selectedDisplays: AsyncStream<IslandDisplay>
    private let appliedModesContinuation: AsyncStream<IslandMode>.Continuation
    private let selectedDisplaysContinuation: AsyncStream<IslandDisplay>.Continuation
    private let layoutStream: AsyncStream<IslandLayout>
    private let layoutContinuation: AsyncStream<IslandLayout>.Continuation

    init() {
        (appliedModes, appliedModesContinuation) = AsyncStream.makeStream(of: IslandMode.self)
        (selectedDisplays, selectedDisplaysContinuation) = AsyncStream.makeStream(of: IslandDisplay.self)
        (layoutStream, layoutContinuation) = AsyncStream.makeStream(of: IslandLayout.self)
    }

    func apply(_ mode: IslandMode) async {
        appliedModesContinuation.yield(mode)
    }

    func select(_ display: IslandDisplay) async {
        selectedDisplaysContinuation.yield(display)
    }

    func layouts() async -> AsyncStream<IslandLayout> {
        layoutStream
    }

    func send(_ layout: IslandLayout) {
        layoutContinuation.yield(layout)
    }
}
