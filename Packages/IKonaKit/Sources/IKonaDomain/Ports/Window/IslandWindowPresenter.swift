/// Puts the island on screen. Implemented by the window adapter in Infrastructure.
public protocol IslandWindowPresenter: Sendable {
    /// Shows, hides or resizes the island for `mode`.
    func apply(_ mode: IslandMode) async

    /// Moves the island to the screen chosen by `display`.
    func select(_ display: IslandDisplay) async

    /// The current layout first, then every change (display added or removed, resolution change).
    /// Each call returns a new stream.
    func layouts() async -> AsyncStream<IslandLayout>
}
