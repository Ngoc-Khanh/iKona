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

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: Bool.self)
        (clickStream, clickContinuation) = AsyncStream.makeStream(of: Void.self)
        (regionStream, regionContinuation) = AsyncStream.makeStream(of: IslandHoverRegion?.self)
    }

    func pointerRegionChanges() async -> AsyncStream<IslandHoverRegion?> {
        regionStream
    }

    func send(region: IslandHoverRegion?) {
        regionContinuation.yield(region)
    }

    func pointerInsideChanges() async -> AsyncStream<Bool> {
        stream
    }

    func clicks() async -> AsyncStream<Void> {
        clickStream
    }

    func send(_ isInside: Bool) {
        continuation.yield(isInside)
        regionContinuation.yield(isInside ? .center : nil)
    }

    func click() {
        clickContinuation.yield()
    }

    func finish() {
        continuation.finish()
        clickContinuation.finish()
        regionContinuation.finish()
    }
}
