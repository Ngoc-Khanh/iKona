import IKonaDomain

public struct DefaultObserveIslandPullUseCase: ObserveIslandPullUseCase {
    private let islandPullSource: any IslandPullSource

    public init(islandPullSource: any IslandPullSource) {
        self.islandPullSource = islandPullSource
    }

    public func execute(_ command: Void) async throws -> ObserveIslandPullResult {
        let inputs = await islandPullSource.pullInputs()
        let (pulls, continuation) = AsyncStream.makeStream(of: IslandPull.self)
        let tracking = Task {
            var tracker = IslandPullTracker()
            for await input in inputs {
                if let pull = tracker.apply(input) { continuation.yield(pull) }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in tracking.cancel() }
        return ObserveIslandPullResult(pulls: pulls)
    }
}
