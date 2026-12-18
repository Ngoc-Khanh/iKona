import IKonaDomain

public struct DefaultObserveIslandHoverUseCase: ObserveIslandHoverUseCase {
    private let islandPointerSource: any IslandPointerSource

    public init(islandPointerSource: any IslandPointerSource) {
        self.islandPointerSource = islandPointerSource
    }

    public func execute(_ command: Void) async throws -> ObserveIslandHoverResult {
        ObserveIslandHoverResult(regions: await islandPointerSource.pointerRegionChanges())
    }
}
