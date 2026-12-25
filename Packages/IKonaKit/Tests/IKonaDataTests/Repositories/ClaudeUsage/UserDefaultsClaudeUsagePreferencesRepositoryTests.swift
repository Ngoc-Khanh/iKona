import IKonaDomain
@testable import IKonaData
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsClaudeUsagePreferencesRepository")
struct UserDefaultsClaudeUsagePreferencesRepositoryTests {
    private let storage = TemporaryDefaults()
    private let enabled = ClaudeUsagePreferences(isEnabled: true, isPinned: true)

    @Test("an empty store loads the feature disabled")
    func emptyLoadsDefaults() async {
        defer { storage.remove() }
        let repository = UserDefaultsClaudeUsagePreferencesRepository(defaults: storage.defaults)
        #expect(await repository.load() == ClaudeUsagePreferences(isEnabled: false))
    }

    @Test("saved preferences load in a new repository on the same defaults")
    func roundTrip() async {
        defer { storage.remove() }
        await UserDefaultsClaudeUsagePreferencesRepository(defaults: storage.defaults).save(enabled)

        #expect(await UserDefaultsClaudeUsagePreferencesRepository(defaults: storage.defaults).load() == enabled)
        #expect(storage.storedValues["claudeUsage.preferences"] != nil)
    }

    @Test("preferences saved before pinning existed load unpinned")
    func missingPinLoadsUnpinned() async {
        defer { storage.remove() }
        storage.defaults.set(["isEnabled": true], forKey: "claudeUsage.preferences")
        let repository = UserDefaultsClaudeUsagePreferencesRepository(defaults: storage.defaults)

        #expect(await repository.load() == ClaudeUsagePreferences(isEnabled: true, isPinned: false))
    }

    @Test("changes yields the current value first, then every save", .timeLimit(.minutes(1)))
    func broadcastsChanges() async {
        defer { storage.remove() }
        let repository = UserDefaultsClaudeUsagePreferencesRepository(defaults: storage.defaults)
        var changes = await repository.changes().makeAsyncIterator()
        #expect(await changes.next() == .default)

        await repository.save(enabled)

        #expect(await changes.next() == enabled)
    }

    @Test("a subscriber is removed when its stream terminates", .timeLimit(.minutes(1)))
    func removesTerminatedSubscriber() async {
        defer { storage.remove() }
        let repository = UserDefaultsClaudeUsagePreferencesRepository(defaults: storage.defaults)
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
