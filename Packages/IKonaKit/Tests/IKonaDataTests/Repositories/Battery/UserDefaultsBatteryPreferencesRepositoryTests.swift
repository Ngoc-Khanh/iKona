@testable import IKonaData
import IKonaDomain
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsBatteryPreferencesRepository")
struct UserDefaultsBatteryPreferencesRepositoryTests {
    private let storage = TemporaryDefaults()

    @Test("loads defaults and persists preferences across repository instances")
    func roundTrip() async {
        defer { storage.remove() }
        let repository = UserDefaultsBatteryPreferencesRepository(defaults: storage.defaults)
        #expect(await repository.load() == .default)
        var expected = BatteryPreferences.default
        expected.lowBatteryThreshold = 10
        await repository.save(expected)
        #expect(await UserDefaultsBatteryPreferencesRepository(defaults: storage.defaults).load() == expected)
        #expect(storage.storedValues["battery.preferences"] != nil)
    }

    @Test("streams current preferences and subsequent saves", .timeLimit(.minutes(1)))
    func broadcasts() async {
        defer { storage.remove() }
        let repository = UserDefaultsBatteryPreferencesRepository(defaults: storage.defaults)
        var iterator = await repository.changes().makeAsyncIterator()
        #expect(await iterator.next() == .default)
        var changed = BatteryPreferences.default
        changed.playsSoundOnLowBattery = false
        await repository.save(changed)
        #expect(await iterator.next() == changed)
    }
}
