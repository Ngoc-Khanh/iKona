import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Island hover freshness")
struct TrackIslandPointerFreshnessTests {
    private let pointer = FakeIslandPointerSource()
    private let store = IslandStateStore(arbiter: IslandArbiter())

    @Test("resting on any activity opens it")
    func restingOpens() async throws {
        await store.present(IslandFixtures.activity("music"))
        pointer.send(true)
        pointer.finish()

        try await track()

        #expect(await store.currentSnapshot().mode == .expanded)
    }

    @Test("geometry moving under a stationary pointer cannot open an activity", arguments: [
        IslandFixtures.monitor, IslandFixtures.activity("music"),
    ])
    func stationaryPointerStaysCompact(activity: IslandActivity) async throws {
        await store.present(activity)
        pointer.recompute(region: .center)
        pointer.finish()

        try await track()

        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("only an actual exit and re-entry after a synthetic entry opens Monitor", arguments: [false, true])
    func freshEntryAfterGeometryChange(movesOutside: Bool) async throws {
        await store.present(IslandFixtures.monitor)
        pointer.recompute(region: .center)
        pointer.recompute(region: nil)
        if movesOutside { pointer.send(false) }
        pointer.send(true)
        pointer.finish()

        try await track()

        #expect(await store.currentSnapshot().mode == (movesOutside ? .expanded : .compact))
    }

    @Test("synthetic entry still expands the ordinary hidden home")
    func syntheticEntryStillOpensHome() async throws {
        pointer.recompute(region: .center)
        pointer.finish()

        try await track()

        #expect(await store.currentSnapshot().mode == .expanded)
    }

    @Test("a hover started on another activity cannot open the one that replaces it", .timeLimit(.minutes(1)), arguments: [
        IslandFixtures.monitor, IslandFixtures.activity("music"),
    ])
    func pendingHoverDoesNotTransfer(replacement: IslandActivity) async throws {
        let critical = IslandFixtures.activity("critical", priority: .critical)
        await store.present(critical)
        await store.present(replacement)
        let repository = StubGatedIslandPreferencesRepository()
        let useCase = DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer, islandPreferencesRepository: repository, timeProvider: StubTimeProvider(),
            hapticFeedbackPerformer: SpyHapticFeedbackPerformer(), expandIslandUseCase: DefaultExpandIslandUseCase(islandStateStore: store),
            collapseIslandUseCase: DefaultCollapseIslandUseCase(islandStateStore: store), islandStateStore: store
        )
        pointer.send(true)
        pointer.finish()
        let tracking = Task { try await useCase.execute() }
        var loads = repository.started.stream.makeAsyncIterator()
        _ = await loads.next()
        await store.dismiss(activityID: critical.id)
        repository.gate.continuation.finish()
        try await tracking.value
        #expect(await store.currentSnapshot().displayedActivity == replacement)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    private func track() async throws {
        try await DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer, islandPreferencesRepository: FakeIslandPreferencesRepository(),
            timeProvider: StubTimeProvider(), hapticFeedbackPerformer: SpyHapticFeedbackPerformer(),
            expandIslandUseCase: DefaultExpandIslandUseCase(islandStateStore: store),
            collapseIslandUseCase: DefaultCollapseIslandUseCase(islandStateStore: store),
            islandStateStore: store
        ).execute()
    }
}
