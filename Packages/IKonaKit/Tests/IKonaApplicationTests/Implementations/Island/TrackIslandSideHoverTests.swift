import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("TrackIslandHoverUseCase, side hover")
struct TrackIslandSideHoverTests {
    private let pointer = FakeIslandPointerSource()
    private let expandUseCase = SpyExpandIslandUseCase()
    private let store = IslandStateStore(arbiter: IslandArbiter())

    private func run(holdsSideHover: Bool, timeProvider: StubTimeProvider = StubTimeProvider()) async throws {
        await store.present(IslandActivity(
            id: "a", kind: "test", priority: .normal, startedAt: IslandFixtures.start,
            holdsSideHover: holdsSideHover
        ))
        pointer.finish()
        try await DefaultTrackIslandHoverUseCase(
            islandPointerSource: pointer,
            islandPreferencesRepository: FakeIslandPreferencesRepository(),
            timeProvider: timeProvider,
            hapticFeedbackPerformer: SpyHapticFeedbackPerformer(),
            expandIslandUseCase: expandUseCase,
            collapseIslandUseCase: SpyCollapseIslandUseCase(),
            islandStateStore: store
        ).execute()
    }

    @Test("an activity that shows something on side hover is not opened from its sides", arguments: [
        IslandHoverRegion.leading, .trailing,
    ])
    func sideHoverHolds(region: IslandHoverRegion) async throws {
        let timeProvider = StubTimeProvider()
        pointer.send(region: region)

        try await run(holdsSideHover: true, timeProvider: timeProvider)

        #expect(timeProvider.requestedSleeps.isEmpty)
        #expect(await expandUseCase.callCount == 0)
    }

    @Test("moving from such a side to the notch opens it")
    func centerStillOpens() async throws {
        pointer.send(region: .leading)
        pointer.send(region: .center)

        try await run(holdsSideHover: true)

        #expect(await expandUseCase.triggers == [.hover])
    }

    @Test("paused music stays under the pointer after its linger expires, until exit")
    func pausedMusicUnderPointer() async throws {
        pointer.send(region: .leading)
        try await run(holdsSideHover: false)
        await store.dismiss(activityID: "a")
        let source = FakeNowPlayingSource()
        let monitor = DefaultMonitorNowPlayingUseCase(
            nowPlayingSource: source, timeProvider: StubTimeProvider(),
            presentIslandActivityUseCase: DefaultPresentIslandActivityUseCase(islandActivityRouter: store),
            dismissIslandActivityUseCase: DefaultDismissIslandActivityUseCase(islandActivityRouter: store)
        )
        let task = Task { try await monitor.execute() }
        await source.waitForSubscription()
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(MusicFixtures.nowPlaying(isPlaying: false))
        await source.finish()
        try await task.value

        #expect(await store.currentSnapshot().displayedActivity?.kind == .music)
    }

    @Test("other activities open from their sides too")
    func sideHoverOpensOthers() async throws {
        pointer.send(region: .leading)

        try await run(holdsSideHover: false)

        #expect(await expandUseCase.triggers == [.hover])
    }
}
