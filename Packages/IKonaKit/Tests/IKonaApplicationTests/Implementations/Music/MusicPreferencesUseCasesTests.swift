import IKonaApplication
import IKonaDomain
import Testing

@Suite("Music preferences use cases")
struct MusicPreferencesUseCasesTests {
    private let repository = FakeMusicPreferencesRepository()

    @Test("observe streams the current preferences, then each change")
    func observe() async throws {
        let result = try await DefaultObserveMusicPreferencesUseCase(musicPreferencesRepository: repository).execute()
        var preferences = result.preferences.makeAsyncIterator()
        #expect(await preferences.next() == .default)

        await repository.save(MusicPreferences(accessory: .repeat))

        #expect(await preferences.next() == MusicPreferences(accessory: .repeat))
    }

    @Test("update saves the preferences", arguments: MusicAccessory.allCases)
    func update(accessory: MusicAccessory) async throws {
        try await DefaultUpdateMusicPreferencesUseCase(musicPreferencesRepository: repository)
            .execute(UpdateMusicPreferencesCommand(preferences: MusicPreferences(accessory: accessory)))

        #expect(await repository.preferences == MusicPreferences(accessory: accessory))
    }
}
