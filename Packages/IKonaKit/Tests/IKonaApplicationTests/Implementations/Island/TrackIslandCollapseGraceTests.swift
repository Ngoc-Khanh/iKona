@testable import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Island collapse grace", .timeLimit(.minutes(1)))
struct TrackIslandCollapseGraceTests {
    private let pointer = FakeIslandPointerSource()
    private let haptics = SpyHapticFeedbackPerformer()
    private let store = IslandStateStore(arbiter: IslandArbiter())
    private let music = IslandFixtures.activity("music", priority: .low)
    private let card = IslandActivity(
        id: "battery", kind: "battery", priority: .high, startedAt: IslandFixtures.start, alertStyle: .expanded
    )

    private func track(timeProvider: any TimeProvider) async throws {
        var preferences = IslandPreferences.default
        preferences.expandsOnHover = false
        try await DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer,
            islandPreferencesRepository: FakeIslandPreferencesRepository(preferences),
            timeProvider: timeProvider,
            hapticFeedbackPerformer: haptics,
            expandIslandUseCase: DefaultExpandIslandUseCase(islandStateStore: store),
            collapseIslandUseCase: DefaultCollapseIslandUseCase(islandStateStore: store),
            islandStateStore: store
        ).execute()
    }

    private func openMusic() async {
        await store.present(music)
        await store.expand(trigger: .click)
    }

    private func waitForPointer(inside: Bool) async {
        while await store.currentSnapshot().isPointerInside != inside { await Task.yield() }
    }

    @Test("leaving an open island closes it after 300 ms")
    func closesAfterGrace() async throws {
        await openMusic()
        let timeProvider = StubTimeProvider()
        pointer.send(true)
        pointer.send(false)
        pointer.finish()

        try await track(timeProvider: timeProvider)

        #expect(timeProvider.requestedSleeps == [.milliseconds(300)])
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("leaving a compact island waits for nothing")
    func compactHasNoGrace() async throws {
        await store.present(music)
        let timeProvider = StubTimeProvider()
        pointer.send(true)
        pointer.send(false)
        pointer.finish()

        try await track(timeProvider: timeProvider)

        #expect(timeProvider.requestedSleeps.isEmpty)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("coming back within the grace keeps the island open, without another tap; leaving again waits anew")
    func returningKeepsOpen() async throws {
        await openMusic()
        let timeProvider = StubBlockingTimeProvider()
        var sleeps = timeProvider.sleepStarted.makeAsyncIterator()
        var cancellations = timeProvider.sleepCancelled.makeAsyncIterator()
        let tracking = Task { try await track(timeProvider: timeProvider) }
        pointer.send(true)
        pointer.send(false)
        _ = await sleeps.next()
        #expect(await store.currentSnapshot().mode == .expanded)

        pointer.send(true)
        _ = await cancellations.next()
        await waitForPointer(inside: true)
        #expect(await store.currentSnapshot().mode == .expanded)

        pointer.send(false)
        _ = await sleeps.next()
        #expect(await store.currentSnapshot().mode == .expanded)
        #expect(await haptics.performCount == 1)
        tracking.cancel()
        _ = await tracking.result
    }

    @Test("coming back after the island closed is a new entry")
    func returningLate() async throws {
        await openMusic()
        let tracking = Task { try await track(timeProvider: StubTimeProvider()) }
        pointer.send(true)
        pointer.send(false)
        while await store.currentSnapshot().mode != .compact { await Task.yield() }
        pointer.send(true)
        pointer.finish()
        try await tracking.value

        #expect(await store.currentSnapshot().mode == .compact)
        #expect(await haptics.performCount == 2)
    }

    @Test("a card whose time ran out under the pointer stays through the grace, and for a pointer that comes back")
    func expiredCardStaysThroughGrace() async throws {
        await store.present(music)
        await store.present(card)
        let timeProvider = StubBlockingTimeProvider()
        var sleeps = timeProvider.sleepStarted.makeAsyncIterator()
        let tracking = Task { try await track(timeProvider: timeProvider) }
        pointer.send(true)
        await waitForPointer(inside: true)
        await store.dismiss(activityID: card.id, waitsForPointerExit: true)
        pointer.send(false)
        _ = await sleeps.next()
        #expect(await store.currentSnapshot().displayedActivity == card)

        pointer.send(true)
        await waitForPointer(inside: true)
        #expect(await store.currentSnapshot().displayedActivity == card)
        #expect(await store.currentSnapshot().mode == .expanded)
        tracking.cancel()
        _ = await tracking.result
    }

    @Test("an expired card is gone once the grace ends")
    func expiredCardLeavesAfterGrace() async throws {
        await store.present(music)
        await store.present(card)
        let tracking = Task { try await track(timeProvider: StubTimeProvider()) }
        pointer.send(true)
        await waitForPointer(inside: true)
        await store.dismiss(activityID: card.id, waitsForPointerExit: true)
        pointer.send(false)
        pointer.finish()
        try await tracking.value

        let snapshot = await store.currentSnapshot()
        #expect(snapshot.displayedActivity == music)
        #expect(snapshot.mode == .compact)
    }

    @Test("moving away from an island that shrank off the pointer gives the same grace")
    func movementAfterResize() async throws {
        await openMusic()
        let timeProvider = StubTimeProvider()
        pointer.send(true)
        pointer.recompute(region: nil, expandedSizeChanged: true)
        pointer.send(region: nil)
        pointer.finish()

        try await track(timeProvider: timeProvider)

        #expect(timeProvider.requestedSleeps == [.milliseconds(300)])
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("cancelling during the grace ends tracking without closing the island")
    func cancellation() async {
        await openMusic()
        let timeProvider = StubBlockingTimeProvider()
        var sleeps = timeProvider.sleepStarted.makeAsyncIterator()
        let tracking = Task { try await track(timeProvider: timeProvider) }
        pointer.send(true)
        pointer.send(false)
        pointer.finish()
        _ = await sleeps.next()

        tracking.cancel()
        _ = await tracking.result

        #expect(await store.currentSnapshot().mode == .expanded)
    }
}
