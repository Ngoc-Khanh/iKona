import IKonaDomain

public struct DefaultObserveIslandPreferencesUseCase: ObserveIslandPreferencesUseCase {
    private let islandPreferencesRepository: any IslandPreferencesRepository

    public init(islandPreferencesRepository: any IslandPreferencesRepository) {
        self.islandPreferencesRepository = islandPreferencesRepository
    }

    public func execute(_ command: Void) async throws -> ObserveIslandPreferencesResult {
        ObserveIslandPreferencesResult(preferences: await islandPreferencesRepository.changes())
    }
}
