import IKonaApplication
import IKonaDomain

/// Serves one stream of snapshots the test feeds with `send(_:)`.
public final class StubObserveIslandStateUseCase: ObserveIslandStateUseCase {
    private let stream: AsyncStream<IslandSnapshot>
    private let continuation: AsyncStream<IslandSnapshot>.Continuation

    public init() {
        (stream, continuation) = AsyncStream.makeStream(of: IslandSnapshot.self)
    }

    public func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        ObserveIslandStateResult(snapshots: stream)
    }

    public func send(_ snapshot: IslandSnapshot) {
        continuation.yield(snapshot)
    }
}
