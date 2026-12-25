/// Puts the island on screen. Implemented by the window adapter in Infrastructure.
public protocol IslandWindowPresenter: Sendable {
    /// Shows, hides or resizes the island, qualifying rendered hits with the same snapshot revision.
    func apply(_ mode: IslandMode, monitorPresentationRevision: UInt64, isExpandedMonitor: Bool) async

    /// Moves the island to the screen chosen by `display`.
    func select(_ display: IslandDisplay) async

    /// The display `display` leads to now, without moving the island there; `nil` when the system names none.
    func displayID(for display: IslandDisplay) async -> ConnectedDisplay.ID?

    /// The current layout first, then every change (display added or removed, resolution change).
    /// Each call returns a new stream.
    func layouts() async -> AsyncStream<IslandLayout>
}
