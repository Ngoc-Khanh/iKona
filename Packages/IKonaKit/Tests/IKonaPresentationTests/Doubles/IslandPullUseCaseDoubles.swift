import IKonaApplication
import IKonaDomain

struct StubObserveIslandPullUseCase: ObserveIslandPullUseCase {
    var pulls: [IslandPull] = []

    func execute(_ command: Void) async throws -> ObserveIslandPullResult {
        let pulls = pulls
        return ObserveIslandPullResult(pulls: AsyncStream { continuation in
            pulls.forEach { continuation.yield($0) }
            continuation.finish()
        })
    }
}

actor SpyConfirmIslandPullUseCase: ConfirmIslandPullUseCase {
    private(set) var count = 0

    func execute(_ command: Void) async throws { count += 1 }
}
