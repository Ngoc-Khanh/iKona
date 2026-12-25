import IKonaDomain

public struct DefaultObserveIslandLayoutUseCase: ObserveIslandLayoutUseCase {
    private let islandWindowPresenter: any IslandWindowPresenter

    public init(islandWindowPresenter: any IslandWindowPresenter) {
        self.islandWindowPresenter = islandWindowPresenter
    }

    public func execute(_ command: Void) async throws -> ObserveIslandLayoutResult {
        ObserveIslandLayoutResult(layouts: await islandWindowPresenter.layouts())
    }
}
