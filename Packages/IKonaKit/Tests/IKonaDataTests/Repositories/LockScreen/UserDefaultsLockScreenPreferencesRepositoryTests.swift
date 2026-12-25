@testable import IKonaData
import IKonaDomain
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsLockScreenPreferencesRepository")
struct UserDefaultsLockScreenPreferencesRepositoryTests {
    private let storage = TemporaryDefaults()

    @Test("loads defaults and persists preferences across repository instances")
    func roundTrip() async {
        defer { storage.remove() }
        let repository = UserDefaultsLockScreenPreferencesRepository(defaults: storage.defaults)
        #expect(await repository.load() == .default)
        let expected = LockScreenPreferences(isEnabled: false)
        await repository.save(expected)
        #expect(await UserDefaultsLockScreenPreferencesRepository(defaults: storage.defaults).load() == expected)
        #expect(storage.storedValues["lockScreen.preferences"] != nil)
    }

    @Test("streams current preferences and subsequent saves")
    func broadcasts() async {
        defer { storage.remove() }
        let repository = UserDefaultsLockScreenPreferencesRepository(defaults: storage.defaults)
        var iterator = await repository.changes().makeAsyncIterator()
        #expect(await iterator.next() == .default)
        await repository.save(LockScreenPreferences(isEnabled: false))
        #expect(await iterator.next() == LockScreenPreferences(isEnabled: false))
    }
}
