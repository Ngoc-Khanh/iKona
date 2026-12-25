import IKonaApplication
import IKonaDomain
import Testing

@Suite("Battery preferences use cases")
struct BatteryPreferencesUseCasesTests {
    private let repository = FakeBatteryPreferencesRepository()

    @Test("observe streams the current preferences and changes")
    func observe() async throws {
        let result = try await DefaultObserveBatteryPreferencesUseCase(repository: repository).execute()
        var iterator = result.preferences.makeAsyncIterator()
        #expect(await iterator.next() == .default)
        var changed = BatteryPreferences.default
        changed.lowBatteryThreshold = 30
        await repository.save(changed)
        #expect(await iterator.next() == changed)
    }

    @Test("update saves preferences")
    func update() async throws {
        var value = BatteryPreferences.default
        value.lowBatteryThreshold = 30
        try await DefaultUpdateBatteryPreferencesUseCase(repository: repository)
            .execute(UpdateBatteryPreferencesCommand(preferences: value))
        #expect(await repository.load() == value)
    }
}
