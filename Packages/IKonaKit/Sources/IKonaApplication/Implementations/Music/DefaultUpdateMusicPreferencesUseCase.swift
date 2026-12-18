import IKonaDomain

public struct DefaultUpdateMusicPreferencesUseCase: UpdateMusicPreferencesUseCase {
    private let musicPreferencesRepository: any MusicPreferencesRepository

    public init(musicPreferencesRepository: any MusicPreferencesRepository) {
        self.musicPreferencesRepository = musicPreferencesRepository
    }

    public func execute(_ command: UpdateMusicPreferencesCommand) async throws {
        await musicPreferencesRepository.save(command.preferences)
    }
}
