@testable import IKonaData
import IKonaDomain
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsCalendarPreferencesRepository")
struct UserDefaultsCalendarPreferencesRepositoryTests {
    private let storage = TemporaryDefaults()

    @Test("loads defaults and persists preferences across repository instances")
    func roundTrip() async {
        defer { storage.remove() }
        let repository = UserDefaultsCalendarPreferencesRepository(defaults: storage.defaults)
        #expect(await repository.load() == .default)
        var expected = CalendarPreferences.default
        expected.alertLeadMinutes = 10
        await repository.save(expected)
        #expect(await UserDefaultsCalendarPreferencesRepository(defaults: storage.defaults).load() == expected)
        #expect(storage.storedValues["calendar.preferences"] != nil)
    }

    @Test("streams current preferences and subsequent saves", .timeLimit(.minutes(1)))
    func broadcasts() async {
        defer { storage.remove() }
        let repository = UserDefaultsCalendarPreferencesRepository(defaults: storage.defaults)
        var iterator = await repository.changes().makeAsyncIterator()
        #expect(await iterator.next() == .default)
        var changed = CalendarPreferences.default
        changed.alertsBeforeEvent = false
        await repository.save(changed)
        #expect(await iterator.next() == changed)
    }
}
