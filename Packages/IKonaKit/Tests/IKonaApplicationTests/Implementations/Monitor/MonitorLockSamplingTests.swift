import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Monitor sampling across screen lock")
struct MonitorLockSamplingTests {
    @Test(arguments: [false, true])
    func stopsWhenTheIndicatorIsDisabledOrCannotShow(indicatorEnabled: Bool) async throws {
        let store = IslandStateStore(arbiter: IslandArbiter())
        let source = FakeScreenLockSource()
        let presenter = SpyIslandLockScreenPresenter(isAvailable: false)
        let preferences = FakeLockScreenPreferencesRepository(.init(isEnabled: indicatorEnabled))
        let metrics = FakeMonitorMetricsSource()
        let power = FakeMonitorPowerSource()
        let clock = FakeMonitorClock()
        let observe = DefaultObserveMonitorReadingsUseCase(
            observeIslandStateUseCase: DefaultObserveIslandStateUseCase(islandStateStore: store),
            monitorMetricsSource: metrics, powerSourceMonitor: power, screenLockSource: source, timeProvider: clock
        )
        let monitorLock = DefaultMonitorScreenLockUseCase(
            screenLockSource: source, lockScreenPresenter: presenter, preferencesRepository: preferences,
            store: LockScreenStore(), soundPlayer: SpyScreenLockSoundPlayer(), timeProvider: clock,
            presentIslandActivityUseCase: DefaultPresentIslandActivityUseCase(islandActivityRouter: store),
            dismissIslandActivityUseCase: DefaultDismissIslandActivityUseCase(islandActivityRouter: store)
        )
        let indicator = Task { try await monitorLock.execute() }
        let updates = SpyMonitorUpdates()
        let stream = try await observe.execute()
        let observation = Task { await updates.consume(stream) }
        defer { indicator.cancel(); observation.cancel() }
        try #require(await waitUntil { await source.subscriptions == 2 })
        await store.present(IslandFixtures.monitor)
        await store.expand(trigger: .click)
        try #require(await waitUntil { clock.sleepers(for: .seconds(1)) == 2
            && clock.sleepers(for: .seconds(15)) == 1 })
        let prior = try #require(await updates.latest?.activeSession)

        // Hold the next system call across the lock and restart, as the real adapter can have a read in flight.
        await metrics.delayFirstSystemRead()
        clock.advance(1, waking: .seconds(1))
        try #require(await waitUntil { await metrics.systemReads == 2 })
        do {
            await source.send(.locked)
            if indicatorEnabled {
                try #require(await waitUntil { await presenter.calls == [.show] })
            }
            try #require(await waitUntil { await updates.latest == .inactive })
            #expect(await store.currentSnapshot().displayedActivity == IslandFixtures.monitor)
            #expect(await presenter.calls == (indicatorEnabled ? [.show] : []))
            try #require(await waitUntil { clock.sleepers(for: .seconds(1)) == 0
                && clock.sleepers(for: .seconds(15)) == 0 })
            try #require(await waitUntil { await power.isTerminated() })
            let networkReads = await metrics.networkReads
            clock.advance(15, waking: .seconds(1))
            #expect(await metrics.systemReads == 2)
            #expect(await metrics.networkReads == networkReads)
            #expect(await metrics.storageReads == 1)

            await source.send(.unlocked)
            try #require(await waitUntil {
                await updates.latest?.activeSession?.reading?.memory?.estimatedUsedBytes == 5
            })
            let resumed = try #require(await updates.latest?.activeSession)
            #expect(resumed.id > prior.id)
            #expect(resumed.reading?.cpu == nil)
            await metrics.completeSystemRead()
            try #require(await waitUntil { await metrics.cancelledSystemReadReturned })
            try #require(await waitUntil { await power.subscriptions == 2 })
            await power.send(.init(level: 0.4, isOnPowerAdapter: false))
            try #require(await waitUntil { await updates.latest?.activeSession?.reading?.battery?.level == 0.4 })
            #expect(await updates.latest?.activeSession?.reading?.memory?.estimatedUsedBytes == 5)
        } catch {
            await metrics.completeSystemRead()
            throw error
        }
    }
}

private extension MonitorSessionUpdate {
    var activeSession: (id: UInt64, reading: MonitorReading?)? {
        if case .active(let id, _, let reading, _) = self { return (id, reading) }
        return nil
    }
}
