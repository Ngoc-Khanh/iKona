import IKonaApplication
import IKonaDomain
import Testing

@Suite("SyncIslandWindowUseCase")
struct SyncIslandWindowUseCaseTests {
    private let store = IslandStateStore(arbiter: IslandArbiter())
    private let presenter = SpyIslandWindowPresenter()
    private let repository = FakeIslandPreferencesRepository()

    private func makeUseCase() -> DefaultSyncIslandWindowUseCase {
        DefaultSyncIslandWindowUseCase(
            islandStateStore: store,
            islandWindowPresenter: presenter,
            islandPreferencesRepository: repository
        )
    }

    @Test("each mode change is applied to the window once")
    func appliesModeChanges() async {
        let useCase = makeUseCase()
        let task = Task { try await useCase.execute() }
        defer { task.cancel() }
        var applied = presenter.appliedModes.makeAsyncIterator()

        #expect(await applied.next() == .hidden)

        await store.present(IslandFixtures.activity("music", priority: .low))
        #expect(await applied.next() == .compact)

        // Displayed activity changes but the mode stays compact: nothing is applied.
        await store.present(IslandFixtures.activity("secondary", priority: .high))
        await store.expand(trigger: .click)
        #expect(await applied.next() == .expanded)
    }

    @Test("each display change is selected once")
    func selectsDisplayChanges() async {
        let useCase = makeUseCase()
        let task = Task { try await useCase.execute() }
        defer { task.cancel() }
        var selected = presenter.selectedDisplays.makeAsyncIterator()

        #expect(await selected.next() == .automatic)

        var preferences = IslandPreferences.default
        preferences.display = .mainDisplay
        await repository.save(preferences)
        #expect(await selected.next() == .mainDisplay)

        // Another field changes but the display does not: nothing is selected.
        preferences.expandsOnHover = false
        await repository.save(preferences)
        preferences.display = .automatic
        await repository.save(preferences)
        #expect(await selected.next() == .automatic)
    }

    @Test("cancelling stops both loops", .timeLimit(.minutes(1)))
    func cancellation() async {
        let useCase = makeUseCase()
        let task = Task { try await useCase.execute() }
        var selected = presenter.selectedDisplays.makeAsyncIterator()
        _ = await selected.next()

        task.cancel()

        // Both loops end when their streams see the cancellation, so execute returns without throwing.
        let result = await task.result
        #expect((try? result.get()) != nil)
    }
}
