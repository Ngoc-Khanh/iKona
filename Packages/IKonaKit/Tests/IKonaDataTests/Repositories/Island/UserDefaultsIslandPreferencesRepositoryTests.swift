@testable import IKonaData
import IKonaDomain
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsIslandPreferencesRepository")
struct UserDefaultsIslandPreferencesRepositoryTests {
    private let storage = TemporaryDefaults()
    private let changed = IslandPreferences(display: .mainDisplay, expandsOnHover: false, hoverDelay: .milliseconds(1_500), playsHapticFeedback: true)

    @Test("an empty store loads the defaults")
    func emptyLoadsDefaults() async {
        defer { storage.remove() }
        #expect(await UserDefaultsIslandPreferencesRepository(defaults: storage.defaults).load() == .default)
    }

    @Test("saved preferences load in a new repository on the same defaults")
    func roundTrip() async {
        defer { storage.remove() }
        await UserDefaultsIslandPreferencesRepository(defaults: storage.defaults).save(changed)

        #expect(await UserDefaultsIslandPreferencesRepository(defaults: storage.defaults).load() == changed)
        #expect(storage.storedValues["island.preferences"] != nil)
    }

    @Test("changes yields the current value first, then every save to every subscriber", .timeLimit(.minutes(1)))
    func broadcastsChanges() async {
        defer { storage.remove() }
        let repository = UserDefaultsIslandPreferencesRepository(defaults: storage.defaults)
        var first = await repository.changes().makeAsyncIterator()
        var second = await repository.changes().makeAsyncIterator()
        #expect(await first.next() == .default)
        #expect(await second.next() == .default)

        await repository.save(changed)

        #expect(await first.next() == changed)
        #expect(await second.next() == changed)
    }

    @Test("subscribers and fresh loads see the same clamped delay", .timeLimit(.minutes(1)))
    func broadcastsStoredDelay() async {
        defer { storage.remove() }
        let repository = UserDefaultsIslandPreferencesRepository(defaults: storage.defaults)
        var changes = await repository.changes().makeAsyncIterator()
        #expect(await changes.next() == .default)
        var preferences = changed
        preferences.hoverDelay = .seconds(8)

        await repository.save(preferences)

        var expected = changed
        expected.hoverDelay = .seconds(5)
        #expect(await changes.next() == expected)
        #expect(await UserDefaultsIslandPreferencesRepository(defaults: storage.defaults).load() == expected)
    }

    @Test("a subscriber is removed when its stream terminates", .timeLimit(.minutes(1)))
    func removesTerminatedSubscriber() async {
        defer { storage.remove() }
        let repository = UserDefaultsIslandPreferencesRepository(defaults: storage.defaults)
        let task = Task {
            for await _ in await repository.changes() {}
        }
        while await repository.subscriberCount == 0 {
            await Task.yield()
        }

        task.cancel()
        while await repository.subscriberCount > 0 {
            await Task.yield()
        }
        #expect(await repository.subscriberCount == 0)
    }
}
