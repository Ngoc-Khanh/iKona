import IKonaApplication
import IKonaDomain
import Testing

@Suite("LockScreen use cases")
struct LockScreenUseCasesTests {
    private let repository = FakeLockScreenPreferencesRepository()

    @Test("observe preferences streams the current value and changes")
    func observePreferences() async throws {
        let result = try await DefaultObserveLockScreenPreferencesUseCase(repository: repository).execute()
        var iterator = result.preferences.makeAsyncIterator()
        #expect(await iterator.next() == .default)
        await repository.save(LockScreenPreferences(isEnabled: false))
        #expect(await iterator.next() == LockScreenPreferences(isEnabled: false))
    }

    @Test("update saves preferences")
    func update() async throws {
        let value = LockScreenPreferences(isEnabled: false)
        try await DefaultUpdateLockScreenPreferencesUseCase(repository: repository)
            .execute(UpdateLockScreenPreferencesCommand(preferences: value))
        #expect(await repository.load() == value)
    }

    @Test("observe screen lock streams the store's state, starting unlocked, without repeats")
    func observeScreenLock() async throws {
        let store = LockScreenStore()
        let result = try await DefaultObserveScreenLockUseCase(store: store).execute()
        var iterator = result.states.makeAsyncIterator()
        #expect(await iterator.next() == .unlocked)
        await store.update(.unlocked)
        await store.update(.locked)
        #expect(await iterator.next() == .locked)
    }
}
