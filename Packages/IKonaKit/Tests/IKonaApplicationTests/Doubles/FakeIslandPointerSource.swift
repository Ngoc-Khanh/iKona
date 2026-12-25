import IKonaDomain

/// A pointer the test moves with `send(_:)`, over a region with `send(region:)`, and clicks with
/// `click()`; `finish()` ends every stream.
final class FakeIslandPointerSource: IslandPointerSource {
    private let stream: AsyncStream<Bool>
    private let continuation: AsyncStream<Bool>.Continuation
    private let clickStream: AsyncStream<Void>
    private let clickContinuation: AsyncStream<Void>.Continuation
    private let regionStream: AsyncStream<IslandHoverRegion?>
    private let regionContinuation: AsyncStream<IslandHoverRegion?>.Continuation
    private let updateStream: AsyncStream<IslandPointerUpdate>
    private let updateContinuation: AsyncStream<IslandPointerUpdate>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: Bool.self)
        (clickStream, clickContinuation) = AsyncStream.makeStream(of: Void.self)
        (regionStream, regionContinuation) = AsyncStream.makeStream(of: IslandHoverRegion?.self)
        (updateStream, updateContinuation) = AsyncStream.makeStream(of: IslandPointerUpdate.self)
    }

    func pointerUpdates() async -> AsyncStream<IslandPointerUpdate> {
        updateStream
    }

    func pointerRegionChanges() async -> AsyncStream<IslandHoverRegion?> {
        regionStream
    }

    func send(region: IslandHoverRegion?) {
        publish(region: region, isFromMovement: true)
    }

    func recompute(region: IslandHoverRegion?, expandedSizeChanged: Bool = false) {
        publish(region: region, isFromMovement: false, waitsForMovementToCollapse: expandedSizeChanged)
    }

    private func publish(
        region: IslandHoverRegion?, isFromMovement: Bool, waitsForMovementToCollapse: Bool = false
    ) {
        regionContinuation.yield(region)
        updateContinuation.yield(IslandPointerUpdate(
            region: region, isFromMovement: isFromMovement, waitsForMovementToCollapse: waitsForMovementToCollapse
        ))
    }

    func pointerInsideChanges() async -> AsyncStream<Bool> {
        stream
    }

    func clicks() async -> AsyncStream<Void> {
        clickStream
    }

    func send(_ isInside: Bool) {
        continuation.yield(isInside)
        send(region: isInside ? .center : nil)
    }

    func click() {
        clickContinuation.yield()
    }

    func finish() {
        continuation.finish()
        clickContinuation.finish()
        regionContinuation.finish()
        updateContinuation.finish()
    }
}
