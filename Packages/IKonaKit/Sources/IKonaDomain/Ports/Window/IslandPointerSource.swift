/// Reports the pointer over the visible island.
public protocol IslandPointerSource: Sendable {
    /// The current value first, then `true`/`false` on every change. Each call returns a new stream.
    func pointerInsideChanges() async -> AsyncStream<Bool>

    /// The region under the pointer, or `nil` outside the island: the current value first, then every
    /// change. Each call returns a new stream.
    func pointerRegionChanges() async -> AsyncStream<IslandHoverRegion?>

    /// The current region (not movement), then samples that distinguish actual movement from geometry.
    func pointerUpdates() async -> AsyncStream<IslandPointerUpdate>

    /// One element per click on the hidden island resting behind a notch, which has no content to take
    /// it. The compact and expanded islands handle their own clicks. Each call returns a new stream.
    func clicks() async -> AsyncStream<Void>
}
