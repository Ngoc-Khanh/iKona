import IKonaDomain

public struct DefaultUpdateIslandPreferencesUseCase: UpdateIslandPreferencesUseCase {
    private let islandPreferencesRepository: any IslandPreferencesRepository

    public init(islandPreferencesRepository: any IslandPreferencesRepository) {
        self.islandPreferencesRepository = islandPreferencesRepository
    }

    public func execute(_ command: UpdateIslandPreferencesCommand) async throws {
        guard IslandPreferences.hoverDelayRange.contains(command.preferences.hoverDelay) else {
            throw IslandPreferencesError.hoverDelayOutOfRange
        }
        await islandPreferencesRepository.save(command.preferences)
    }
}
