@testable import IKonaData
import IKonaDomain
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsMusicPreferencesRepository")
struct UserDefaultsMusicPreferencesRepositoryTests {
    private let storage = TemporaryDefaults()
    private let changed = MusicPreferences(accessory: .repeat, mediaKeyStyle: .droplet)

    @Test("an empty store loads the defaults")
    func emptyLoadsDefaults() async {
        defer { storage.remove() }
        #expect(await UserDefaultsMusicPreferencesRepository(defaults: storage.defaults).load() == .default)
    }

    @Test("saved preferences load in a new repository on the same defaults")
    func roundTrip() async {
        defer { storage.remove() }
        await UserDefaultsMusicPreferencesRepository(defaults: storage.defaults).save(changed)

        #expect(await UserDefaultsMusicPreferencesRepository(defaults: storage.defaults).load() == changed)
        #expect(storage.storedValues["music.preferences"] != nil)
    }

    @Test("changes yields the current value first, then every save to every subscriber", .timeLimit(.minutes(1)))
    func broadcastsChanges() async {
        defer { storage.remove() }
        let repository = UserDefaultsMusicPreferencesRepository(defaults: storage.defaults)
        var first = await repository.changes().makeAsyncIterator()
        var second = await repository.changes().makeAsyncIterator()
        #expect(await first.next() == .default)
        #expect(await second.next() == .default)

        await repository.save(changed)

        #expect(await first.next() == changed)
        #expect(await second.next() == changed)
    }

    @Test("a subscriber is removed when its stream terminates", .timeLimit(.minutes(1)))
    func removesTerminatedSubscriber() async {
        defer { storage.remove() }
        let repository = UserDefaultsMusicPreferencesRepository(defaults: storage.defaults)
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
