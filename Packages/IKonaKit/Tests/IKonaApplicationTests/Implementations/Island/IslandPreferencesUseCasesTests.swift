import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Island preferences use cases")
struct IslandPreferencesUseCasesTests {
    private let repository = FakeIslandPreferencesRepository()
    private let changed = IslandPreferences(display: .mainDisplay, expandsOnHover: false, hoverDelay: .milliseconds(2_500), playsHapticFeedback: true)

    @Test("observe streams the current preferences, then each change")
    func observe() async throws {
        let result = try await DefaultObserveIslandPreferencesUseCase(islandPreferencesRepository: repository).execute()
        var preferences = result.preferences.makeAsyncIterator()
        #expect(await preferences.next() == .default)

        await repository.save(changed)

        #expect(await preferences.next() == changed)
    }

    @Test("update saves valid preferences")
    func update() async throws {
        try await DefaultUpdateIslandPreferencesUseCase(islandPreferencesRepository: repository)
            .execute(UpdateIslandPreferencesCommand(preferences: changed))

        #expect(await repository.preferences == changed)
    }

    @Test("update rejects a hover delay outside the allowed range", arguments: [Duration.milliseconds(900), .milliseconds(5_100)])
    func rejectsOutOfRange(delay: Duration) async {
        var preferences = IslandPreferences.default
        preferences.hoverDelay = delay
        let useCase = DefaultUpdateIslandPreferencesUseCase(islandPreferencesRepository: repository)

        await #expect(throws: IslandPreferencesError.hoverDelayOutOfRange) {
            try await useCase.execute(UpdateIslandPreferencesCommand(preferences: preferences))
        }
        #expect(await repository.saveCount == 0)
    }
}
