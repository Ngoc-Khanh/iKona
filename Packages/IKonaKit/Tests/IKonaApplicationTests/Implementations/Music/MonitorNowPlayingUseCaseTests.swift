import IKonaApplication
import IKonaDomain
import Testing
import IKonaApplicationTestSupport

@Suite("MonitorNowPlayingUseCase")
struct MonitorNowPlayingUseCaseTests {
    private let source = FakeNowPlayingSource()
    private let presentUseCase = SpyPresentIslandActivityUseCase()
    private let dismissUseCase = SpyDismissIslandActivityUseCase()
    private let activityID = DefaultMonitorNowPlayingUseCase.activityID

    private func startMonitoring(timeProvider: any TimeProvider) async -> Task<Void, any Error> {
        let useCase = DefaultMonitorNowPlayingUseCase(
            nowPlayingSource: source,
            timeProvider: timeProvider,
            presentIslandActivityUseCase: presentUseCase,
            dismissIslandActivityUseCase: dismissUseCase
        )
        let task = Task { try await useCase.execute() }
        await source.waitForSubscription()
        return task
    }

    private var activity: IslandActivity {
        IslandActivity(id: activityID, kind: .music, priority: .low, startedAt: IslandFixtures.start)
    }

    @Test("playback presents one low-priority music activity, not one per update")
    func presentsOnce() async throws {
        let task = await startMonitoring(timeProvider: StubTimeProvider())
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(MusicFixtures.nowPlaying(title: "Next", isPlaying: true))
        await source.finish()
        try await task.value

        #expect(await presentUseCase.presented == [activity])
        #expect(await dismissUseCase.dismissedIDs.isEmpty)
    }

    @Test("nothing playing dismisses the activity at once")
    func dismissesWhenGone() async throws {
        let timeProvider = StubTimeProvider()
        let task = await startMonitoring(timeProvider: timeProvider)
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(nil)
        await source.finish()
        try await task.value

        #expect(await dismissUseCase.dismissedIDs == [activityID])
        #expect(timeProvider.requestedSleeps.isEmpty)
    }

    @Test("pausing keeps the activity for ten seconds, then dismisses it")
    func lingersAfterPause() async throws {
        let timeProvider = StubTimeProvider()
        let task = await startMonitoring(timeProvider: timeProvider)
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(MusicFixtures.nowPlaying(isPlaying: false))
        await source.finish()
        try await task.value

        #expect(timeProvider.requestedSleeps == [.seconds(10)])
        #expect(await dismissUseCase.dismissedIDs == [activityID])
    }

    @Test("resuming within the linger keeps the activity")
    func resumeCancelsDismissal() async throws {
        let timeProvider = StubBlockingTimeProvider()
        var started = timeProvider.sleepStarted.makeAsyncIterator()
        var cancelled = timeProvider.sleepCancelled.makeAsyncIterator()
        let task = await startMonitoring(timeProvider: timeProvider)
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(MusicFixtures.nowPlaying(isPlaying: false))
        _ = await started.next()
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        _ = await cancelled.next()
        await source.finish()
        try await task.value

        #expect(await presentUseCase.presented == [activity])
        #expect(await dismissUseCase.dismissedIDs.isEmpty)
    }

    @Test("playback that resumes after the linger presents the activity again")
    func presentsAgainAfterDismissal() async throws {
        let task = await startMonitoring(timeProvider: StubTimeProvider())
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(MusicFixtures.nowPlaying(isPlaying: false))
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.finish()
        try await task.value

        #expect(await presentUseCase.presented.count == 2)
    }

    @Test("music already paused at launch shows nothing")
    func pausedAtLaunch() async throws {
        await source.publish(MusicFixtures.nowPlaying(isPlaying: false))
        let task = await startMonitoring(timeProvider: StubTimeProvider())
        await source.finish()
        try await task.value

        #expect(await presentUseCase.presented.isEmpty)
        #expect(await dismissUseCase.dismissedIDs.isEmpty)
    }

    @Test("a failed presentation does not stop monitoring")
    func survivesPresentationFailure() async throws {
        await presentUseCase.failNext(with: MusicError.sourceUnavailable)
        let task = await startMonitoring(timeProvider: StubTimeProvider())
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(MusicFixtures.nowPlaying(title: "Next", isPlaying: true))
        await source.finish()
        try await task.value

        #expect(await presentUseCase.presented == [activity])
    }
}
