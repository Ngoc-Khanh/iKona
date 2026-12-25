import IKonaDomain

/// Holds a preferences read until the test releases it.
struct StubGatedIslandPreferencesRepository: IslandPreferencesRepository {
    let started = AsyncStream.makeStream(of: Void.self)
    let gate = AsyncStream.makeStream(of: Void.self)

    func load() async -> IslandPreferences {
        started.continuation.yield()
        var release = gate.stream.makeAsyncIterator()
        _ = await release.next()
        return .default
    }

    func save(_ preferences: IslandPreferences) async {}

    func changes() async -> AsyncStream<IslandPreferences> {
        AsyncStream { $0.finish() }
    }
}
