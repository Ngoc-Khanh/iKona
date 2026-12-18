import IKonaDomain

public struct DefaultObserveMusicPreferencesUseCase: ObserveMusicPreferencesUseCase {
    private let musicPreferencesRepository: any MusicPreferencesRepository

    public init(musicPreferencesRepository: any MusicPreferencesRepository) {
        self.musicPreferencesRepository = musicPreferencesRepository
    }

    public func execute(_ command: Void) async throws -> ObserveMusicPreferencesResult {
        ObserveMusicPreferencesResult(preferences: await musicPreferencesRepository.changes())
    }
}
