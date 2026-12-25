import IKonaApplication
import IKonaDomain
import Testing
import IKonaApplicationTestSupport

@Suite("TrackIslandHoverUseCase")
struct TrackIslandHoverUseCaseTests {
    private let pointer = FakeIslandPointerSource()
    private let expandUseCase = SpyExpandIslandUseCase()
    private let collapseUseCase = SpyCollapseIslandUseCase()
    private let haptics = SpyHapticFeedbackPerformer()
    private let store = IslandStateStore(arbiter: IslandArbiter())

    private func makeUseCase(
        timeProvider: any TimeProvider,
        preferences: IslandPreferences = .default
    ) -> DefaultTrackIslandHoverUseCase {
        DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer,
            islandPreferencesRepository: FakeIslandPreferencesRepository(preferences),
            timeProvider: timeProvider,
            hapticFeedbackPerformer: haptics,
            expandIslandUseCase: expandUseCase,
            collapseIslandUseCase: collapseUseCase,
            islandStateStore: store
        )
    }

    @Test("resting on the island expands it after the hover delay")
    func expandsAfterDelay() async throws {
        let timeProvider = StubTimeProvider()
        pointer.send(true)
        pointer.finish()

        try await makeUseCase(timeProvider: timeProvider).execute()

        #expect(timeProvider.requestedSleeps == [IslandPreferences.default.hoverDelay])
        #expect(await expandUseCase.triggers == [.hover])
    }

    @Test("leaving before the delay does not expand")
    func leavingEarlyDoesNotExpand() async throws {
        pointer.send(true)
        pointer.send(false)
        pointer.finish()

        try await makeUseCase(timeProvider: StubBlockingTimeProvider()).execute()

        #expect(await expandUseCase.callCount == 0)
    }

    @Test("leaving the island collapses it")
    func leavingCollapses() async throws {
        pointer.send(false)
        pointer.finish()

        try await makeUseCase(timeProvider: StubTimeProvider()).execute()

        #expect(await collapseUseCase.callCount == 1)
        #expect(await expandUseCase.callCount == 0)
    }

    @Test("only expanded size changes defer a synthetic exit until physical motion", arguments: [
        (true, false, 0), (true, true, 1), (false, false, 1),
    ])
    func expandedResizeWaitsForPhysicalExit(expandedSizeChanged: Bool, movesOutside: Bool, collapses: Int) async throws {
        await store.present(IslandFixtures.activity("music"))
        await store.expand(trigger: .click)
        var preferences = IslandPreferences.default
        preferences.expandsOnHover = false
        pointer.send(region: .trailing)
        pointer.recompute(region: nil, expandedSizeChanged: expandedSizeChanged)
        if movesOutside { pointer.send(region: nil) }
        pointer.finish()

        try await makeUseCase(timeProvider: StubTimeProvider(), preferences: preferences).execute()

        #expect(await !store.currentSnapshot().isPointerInside)
        #expect(await collapseUseCase.callCount == collapses)
    }

    @Test("a concealed island neither plays haptics nor expands on hover")
    func concealedIgnoresHover() async throws {
        let timeProvider = StubTimeProvider()
        await store.present(IslandFixtures.activity("music"))
        await store.conceal()
        pointer.send(true)
        pointer.finish()

        try await makeUseCase(timeProvider: timeProvider).execute()

        #expect(await haptics.performCount == 0)
        #expect(timeProvider.requestedSleeps.isEmpty)
        #expect(await expandUseCase.callCount == 0)
    }

    @Test("cancelling after the pointer stream ends cancels a pending expand", .timeLimit(.minutes(1)))
    func cancellationAfterStreamEndsCancelsPendingExpand() async {
        let timeProvider = StubBlockingTimeProvider()
        let useCase = makeUseCase(timeProvider: timeProvider)
        pointer.send(true)
        pointer.finish()
        let task = Task { try await useCase.execute() }
        var sleepStarted = timeProvider.sleepStarted.makeAsyncIterator()
        _ = await sleepStarted.next()

        task.cancel()
        _ = await task.result

        #expect(await expandUseCase.callCount == 0)
    }

    @Test("cancelling the use case cancels a pending expand")
    func cancellationCancelsPendingExpand() async {
        let timeProvider = StubBlockingTimeProvider()
        let useCase = makeUseCase(timeProvider: timeProvider)
        pointer.send(true)
        let task = Task { try await useCase.execute() }
        var sleepStarted = timeProvider.sleepStarted.makeAsyncIterator()
        _ = await sleepStarted.next()

        task.cancel()
        _ = await task.result

        #expect(await expandUseCase.callCount == 0)
    }

    @Test("leaving waits for an in-flight expand before collapsing", .timeLimit(.minutes(1)))
    func collapseFollowsInFlightExpand() async throws {
        let log = SpyIslandModeLog()
        let expand = SpyGatedExpandIslandUseCase(log: log)
        let useCase = DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer,
            islandPreferencesRepository: FakeIslandPreferencesRepository(),
            timeProvider: StubTimeProvider(),
            hapticFeedbackPerformer: haptics,
            expandIslandUseCase: expand,
            collapseIslandUseCase: SpyLoggingCollapseIslandUseCase(log: log),
            islandStateStore: store
        )
        pointer.send(true)
        let task = Task { try await useCase.execute() }
        var started = expand.started.stream.makeAsyncIterator()
        _ = await started.next()
        pointer.send(false)
        var cancelled = expand.cancelled.stream.makeAsyncIterator()
        _ = await cancelled.next()
        expand.gate.continuation.finish()
        pointer.finish()
        try await task.value

        #expect(await log.events == ["expand", "collapse"])
    }

    @Test("a failing expand reaches the caller")
    func propagatesExpandFailure() async {
        let useCase = DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer,
            islandPreferencesRepository: FakeIslandPreferencesRepository(),
            timeProvider: StubTimeProvider(),
            hapticFeedbackPerformer: haptics,
            expandIslandUseCase: StubFailingExpandIslandUseCase(),
            collapseIslandUseCase: collapseUseCase,
            islandStateStore: store
        )
        pointer.send(true)
        pointer.finish()

        await #expect(throws: StubError.self) { try await useCase.execute() }
    }

    @Test("the next entry uses the newly enabled hover delay")
    func rereadsPreferencesOnEntry() async throws {
        var preferences = IslandPreferences.default
        preferences.expandsOnHover = false
        let repository = FakeIslandPreferencesRepository(preferences)
        let timeProvider = StubTimeProvider()
        let useCase = DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer, islandPreferencesRepository: repository,
            timeProvider: timeProvider, hapticFeedbackPerformer: haptics,
            expandIslandUseCase: expandUseCase, collapseIslandUseCase: collapseUseCase,
            islandStateStore: store
        )
        let tracking = Task { try await useCase.execute() }
        pointer.send(true)
        pointer.send(false)
        var exits = collapseUseCase.calls.stream.makeAsyncIterator()
        _ = await exits.next()
        #expect(timeProvider.requestedSleeps.isEmpty)

        preferences.expandsOnHover = true
        preferences.hoverDelay = .milliseconds(2_500)
        await repository.save(preferences)
        pointer.send(true)
        pointer.finish()
        try await tracking.value
        #expect(timeProvider.requestedSleeps == [.milliseconds(2_500)])
        #expect(await expandUseCase.callCount == 1)
    }

    @Test("the hover delay comes from the preferences")
    func usesPreferredDelay() async throws {
        let timeProvider = StubTimeProvider()
        var preferences = IslandPreferences.default
        preferences.hoverDelay = .seconds(3)
        pointer.send(true)
        pointer.finish()

        try await makeUseCase(timeProvider: timeProvider, preferences: preferences).execute()

        #expect(timeProvider.requestedSleeps == [.seconds(3)])
        #expect(await expandUseCase.callCount == 1)
    }

    @Test("with hover expansion off, resting on the island does nothing")
    func hoverOff() async throws {
        let timeProvider = StubTimeProvider()
        var preferences = IslandPreferences.default
        preferences.expandsOnHover = false
        pointer.send(true)
        pointer.finish()

        try await makeUseCase(timeProvider: timeProvider, preferences: preferences).execute()

        #expect(timeProvider.requestedSleeps.isEmpty)
        #expect(await expandUseCase.callCount == 0)
    }

    @Test("each time the pointer enters the island the trackpad taps once")
    func tapsOnEachEntry() async throws {
        pointer.send(true)
        pointer.send(false)
        pointer.send(true)
        pointer.finish()

        try await makeUseCase(timeProvider: StubTimeProvider()).execute()

        #expect(await haptics.performCount == 2)
    }

    @Test("with haptic feedback off, entering the island does not tap")
    func hapticsOff() async throws {
        var preferences = IslandPreferences.default
        preferences.playsHapticFeedback = false
        pointer.send(true)
        pointer.finish()

        try await makeUseCase(timeProvider: StubTimeProvider(), preferences: preferences).execute()

        #expect(await haptics.performCount == 0)
        #expect(await expandUseCase.callCount == 1)
    }

    @Test("leaving the island or clicking it does not tap")
    func leavingAndClickingDoNotTap() async throws {
        pointer.send(false)
        pointer.click()
        pointer.finish()

        try await makeUseCase(timeProvider: StubTimeProvider()).execute()

        #expect(await haptics.performCount == 0)
    }

    @Test("a click expands at once")
    func clickExpands() async throws {
        let timeProvider = StubTimeProvider()
        pointer.click()
        pointer.finish()

        try await makeUseCase(timeProvider: timeProvider).execute()

        #expect(timeProvider.requestedSleeps.isEmpty)
        #expect(await expandUseCase.triggers == [.click])
    }

    @Test("a click replaces a pending hover expand", .timeLimit(.minutes(1)))
    func clickCancelsPendingExpand() async throws {
        let timeProvider = StubBlockingTimeProvider()
        let useCase = makeUseCase(timeProvider: timeProvider)
        pointer.send(true)
        let task = Task { try await useCase.execute() }
        var sleepStarted = timeProvider.sleepStarted.makeAsyncIterator()
        _ = await sleepStarted.next()

        pointer.click()
        while await expandUseCase.callCount == 0 {
            await Task.yield()
        }
        pointer.finish()
        try await task.value

        #expect(await expandUseCase.callCount == 1)
    }
}
