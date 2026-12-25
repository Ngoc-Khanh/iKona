import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("MonitorScreenTakeoverUseCase")
struct MonitorScreenTakeoverUseCaseTests {
    private let source = FakeScreenTakeoverSource()
    private let store = IslandStateStore(arbiter: IslandArbiter())
    private let time = FakeLockScreenTimeProvider()
    private let missionControl = ScreenTakeover(isMissionControlOpen: true, isFullScreenAppShown: false)
    private let fullScreen = ScreenTakeover(isMissionControlOpen: false, isFullScreenAppShown: true)

    @Test("a takeover conceals the island at once")
    func takeoverConceals() async {
        await store.present(IslandFixtures.activity("music"))
        await store.expand(trigger: .click)
        let task = start()
        #expect(await waitUntil { await source.subscriptions == 1 })
        await source.send(missionControl)
        #expect(await waitUntil { await store.currentSnapshot().isConcealed })
        #expect(await store.currentSnapshot().mode == .hidden)
        #expect(time.sleeps.isEmpty)
        await stop(task)
    }

    @Test("the end of a takeover reveals the island compact after the reveal delay")
    func endRevealsAfterDelay() async {
        await store.present(IslandFixtures.activity("music"))
        let task = start()
        #expect(await waitUntil { await source.subscriptions == 1 })
        await source.send(fullScreen)
        #expect(await waitUntil { await store.currentSnapshot().isConcealed })
        await source.send(.none)
        #expect(await waitUntil { time.sleeps.count == 1 })
        #expect(time.sleeps == [DefaultMonitorScreenTakeoverUseCase.revealDelay])
        #expect(await store.currentSnapshot().isConcealed)
        time.finishSleep()
        #expect(await waitUntil { await !store.currentSnapshot().isConcealed })
        #expect(await store.currentSnapshot().mode == .compact)
        await stop(task)
    }

    @Test("a new takeover during the reveal delay keeps the island concealed")
    func takeoverDuringDelay() async {
        await store.present(IslandFixtures.activity("music"))
        let task = start()
        #expect(await waitUntil { await source.subscriptions == 1 })
        await source.send(missionControl)
        #expect(await waitUntil { await store.currentSnapshot().isConcealed })
        await source.send(.none)
        #expect(await waitUntil { time.sleeps.count == 1 })
        await source.send(fullScreen)
        try? await Task.sleep(for: .milliseconds(30))
        time.finishSleep()
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await store.currentSnapshot().isConcealed)
        #expect(await store.currentSnapshot().mode == .hidden)
        await stop(task)
    }

    @Test("switching from Mission Control to a full-screen app keeps the island concealed without a reveal")
    func switchBetweenTakeovers() async {
        let task = start()
        #expect(await waitUntil { await source.subscriptions == 1 })
        await source.send(missionControl)
        #expect(await waitUntil { await store.currentSnapshot().isConcealed })
        await source.send(fullScreen)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(time.sleeps.isEmpty)
        #expect(await store.currentSnapshot().isConcealed)
        await stop(task)
    }

    @Test("starting under a takeover conceals the island")
    func startsUnderTakeover() async {
        let source = FakeScreenTakeoverSource(initial: fullScreen)
        let task = start(source: source)
        #expect(await waitUntil { await store.currentSnapshot().isConcealed })
        await stop(task)
    }

    @Test("no takeover leaves the island alone")
    func noTakeover() async {
        await store.present(IslandFixtures.activity("music"))
        let task = start()
        #expect(await waitUntil { await source.subscriptions == 1 })
        await source.send(.none)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(time.sleeps.isEmpty)
        #expect(await store.currentSnapshot().mode == .compact)
        await stop(task)
    }

    @Test("cancellation reveals a concealed island")
    func cancellationReveals() async {
        await store.present(IslandFixtures.activity("music"))
        let task = start()
        #expect(await waitUntil { await source.subscriptions == 1 })
        await source.send(missionControl)
        #expect(await waitUntil { await store.currentSnapshot().isConcealed })
        await stop(task)
        #expect(await !store.currentSnapshot().isConcealed)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    private func start(source: FakeScreenTakeoverSource? = nil) -> Task<Void, any Error> {
        let useCase = DefaultMonitorScreenTakeoverUseCase(
            screenTakeoverSource: source ?? self.source,
            islandStateStore: store,
            timeProvider: time
        )
        return Task { try await useCase.execute() }
    }

    private func stop(_ task: Task<Void, any Error>) async {
        task.cancel()
        _ = try? await task.value
    }
}
