import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("ObserveMonitorReadingsUseCase", .timeLimit(.minutes(1)))
struct ObserveMonitorReadingsUseCaseTests {
    @Test func hiddenDoesNotSampleAndCompactStartsWithoutACPURate() async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        defer { task.cancel() }
        fixture.island.show(.hidden)
        try await fixture.expectInactive()
        #expect(await fixture.metrics.systemReads == 0)
        #expect(await fixture.metrics.networkReads == 0)
        #expect(await fixture.metrics.storageReads == 0)

        fixture.island.show(.compact)
        let initial = try await fixture.reading { $0.memory != nil }
        #expect(initial.cpu == nil)
        #expect(initial.storage == nil)
        #expect(initial.networkSample == nil)
        #expect(await fixture.metrics.networkReads == 0)
        #expect(await fixture.metrics.storageReads == 0)
        try await fixture.advance(1)
        let next = try await fixture.reading { $0.cpu != nil }
        #expect(next.cpu?.busy == 0.5)
    }

    @Test func expansionStartsNetworkBaselineWithoutResettingCPU() async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        defer { task.cancel() }
        fixture.island.show(.compact)
        try await fixture.advance(1)
        let compact = try await fixture.reading { $0.cpu != nil }
        let session = await fixture.updates.latest?.sessionID
        let compactRevision = try #require(await fixture.updates.latest?.modeRevision)
        fixture.island.show(.expanded)
        let expanded = try await fixture.reading { $0.storage != nil && $0.networkSample != nil }
        #expect(expanded.cpuSample == compact.cpuSample)
        #expect(expanded.memorySample == compact.memorySample)
        #expect(expanded.network == nil)
        #expect(await fixture.updates.latest?.sessionID == session)
        let expandedRevision = try #require(await fixture.updates.latest?.modeRevision)
        #expect(expandedRevision > compactRevision)
        try await fixture.advance(2, sleepers: 2)
        let rate = try await fixture.reading { $0.network != nil }
        #expect(rate.network?.downloadBytesPerSecond == 100)
        #expect(rate.network?.uploadBytesPerSecond == 50)
        #expect(await fixture.updates.latest?.modeRevision == expandedRevision)

        fixture.island.show(.compact)
        try #require(await waitUntil { await fixture.updates.latest?.mode == .compact })
        let collapsedRevision = try #require(await fixture.updates.latest?.modeRevision)
        #expect(collapsedRevision > expandedRevision)
        let collapsed = try await fixture.reading { $0.networkSample == nil }
        #expect(collapsed.network == nil)
        #expect(collapsed.storage == nil)
        #expect(collapsed.cpu?.busy == 0.5)
        fixture.island.show(.expanded)
        let reopened = try await fixture.reading { $0.networkSample != nil }
        #expect(reopened.network == nil)
        #expect(reopened.networkSample?.segment != rate.networkSample?.segment)
        let reopenedRevision = try #require(await fixture.updates.latest?.modeRevision)
        #expect(reopenedRevision > collapsedRevision)
        #expect(await fixture.updates.latest?.sessionID == session)
    }

    @Test func networkSegmentsNeverRepeatWithinOneSession() async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        defer { task.cancel() }
        fixture.island.show(.expanded)
        try await fixture.advance(1, sleepers: 2)
        _ = try await fixture.reading { $0.network != nil }
        try await fixture.advance(6, sleepers: 2)
        let gap = try await fixture.reading { $0.network == nil }
        let interrupted = try #require(gap.networkSample)
        try await fixture.advance(1, sleepers: 2)
        let recovered = try await fixture.reading { $0.network != nil }
        #expect(recovered.networkSample?.segment == interrupted.segment)

        fixture.island.show(.compact)
        try #require(await waitUntil { await fixture.updates.latest?.mode == .compact })
        fixture.island.show(.expanded)
        let reopened = try await fixture.reading { $0.networkSample != nil }
        let newBaseline = try #require(reopened.networkSample)
        #expect(newBaseline.sequence > interrupted.sequence)
        #expect(newBaseline.segment > interrupted.segment)
        #expect(reopened.network == nil)
    }

    @Test(arguments: [false, true])
    func replacementOrConcealmentStartsANewBaseline(concealed: Bool) async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        defer { task.cancel() }
        fixture.island.show(.compact)
        try await fixture.advance(1)
        _ = try await fixture.reading { $0.cpu != nil }
        let previousSession = try #require(await fixture.updates.latest?.sessionID)
        fixture.island.show(.compact, matchesMonitor: concealed, concealed: concealed)
        try await fixture.expectInactive()
        #expect(await waitUntil { fixture.clock.sleepers(for: .seconds(1)) == 0 })
        fixture.island.show(.compact)
        try #require(await waitUntil { await (fixture.updates.latest?.sessionID ?? 0) > previousSession })
        let restarted = try await fixture.reading { $0.memory != nil }
        #expect(restarted.cpu == nil)
    }

    @Test func sessionExitDoesNotWaitForOrAcceptAnUncooperativeRead() async throws {
        let fixture = Fixture()
        await fixture.metrics.delayFirstSystemRead()
        let task = try await fixture.observe()
        defer { task.cancel() }
        do {
            fixture.island.show(.compact)
            try #require(await waitUntil { await fixture.metrics.systemReads == 1 })
            #expect(await fixture.updates.latest?.reading == nil)
            let previousSession = await fixture.updates.latest?.sessionID
            fixture.island.show(.hidden)
            try await fixture.expectInactive()
            fixture.island.show(.compact)
            _ = try await fixture.reading { $0.memory != nil }
            #expect(await fixture.updates.latest?.sessionID != previousSession)
            await fixture.metrics.completeSystemRead()
            #expect(await waitUntil { await fixture.metrics.cancelledSystemReadReturned })
            try #require(await waitUntil { await fixture.power.subscriptions == 2 })
            await fixture.power.send(.init(level: 0.4, isOnPowerAdapter: false))
            let merged = try await fixture.reading { $0.battery?.level == 0.4 }
            #expect(merged.memory?.estimatedUsedBytes == 5)
        } catch {
            await fixture.metrics.completeSystemRead()
            throw error
        }
    }

    @Test func slowStorageDoesNotDelayCountersAndCannotReappearAfterCollapse() async throws {
        let fixture = Fixture()
        await fixture.metrics.delayFirstStorageRead()
        let task = try await fixture.observe()
        defer { task.cancel() }
        do {
            fixture.island.show(.expanded)
            try #require(await waitUntil { await fixture.metrics.storageReads == 1 })
            try await fixture.advance(1, sleepers: 2)
            let expanded = try await fixture.reading { $0.cpu != nil && $0.network != nil }
            #expect(expanded.storage == nil)
            fixture.island.show(.compact)
            try #require(await waitUntil { await fixture.updates.latest?.mode == .compact })
            await fixture.metrics.completeStorageRead()
            #expect(await waitUntil { await fixture.metrics.cancelledStorageReadReturned })
            try #require(await waitUntil { await fixture.power.subscriptions == 1 })
            await fixture.power.send(.init(level: 0.7, isOnPowerAdapter: true))
            let compact = try await fixture.reading { $0.battery?.level == 0.7 }
            #expect(compact.storage == nil)
            #expect(compact.network == nil)
            #expect(compact.cpuSample == expanded.cpuSample)
            #expect(compact.memorySample == expanded.memorySample)
            #expect(compact.sampledAt == expanded.sampledAt)
        } catch {
            await fixture.metrics.completeStorageRead()
            throw error
        }
    }

    @Test func storageRefreshDoesNotChangeCounterTimestamps() async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        defer { task.cancel() }
        fixture.island.show(.expanded)
        let first = try await fixture.reading { $0.storage != nil && $0.memorySample != nil && $0.networkSample != nil }
        try #require(await waitUntil { fixture.clock.sleepers(for: .seconds(15)) == 1 })
        fixture.clock.advance(15, waking: .seconds(15))
        try #require(await waitUntil { await fixture.metrics.storageReads == 2 })
        try #require(await waitUntil { fixture.clock.sleepers(for: .seconds(15)) == 1 })
        #expect(await fixture.updates.latest?.reading == first)
    }

    @Test func unavailableAndClockDiscontinuitiesBreakCPUSegments() async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        defer { task.cancel() }
        fixture.island.show(.compact)
        try await fixture.advance(1)
        let first = try await fixture.reading { $0.cpu != nil }

        await fixture.metrics.omitNextCPU()
        try await fixture.advance(1)
        let missing = try await fixture.reading { $0.cpu == nil && $0.sampledAt != first.sampledAt }
        try await fixture.advance(1)
        let baseline = try await fixture.reading { $0.sampledAt != missing.sampledAt }
        #expect(baseline.cpu == nil)
        try await fixture.advance(1)
        let recovered = try await fixture.reading { $0.cpu != nil }
        #expect(recovered.cpuSample?.segment != first.cpuSample?.segment)

        for increment in [0.0, -0.5, 6.0] {
            let previous = try #require(await fixture.updates.latest?.reading?.cpuSample)
            try await fixture.advance(increment)
            let interrupted = try await fixture.reading { $0.cpuSample != previous }
            #expect(interrupted.cpu == nil)
            #expect(interrupted.cpuSample?.segment != previous.segment)
        }
    }

    @Test func cancellingSubscriberCancelsEveryWorkerAndIslandObservation() async throws {
        let fixture = Fixture()
        let task = try await fixture.observe()
        fixture.island.show(.expanded)
        try #require(await waitUntil { fixture.clock.sleepers(for: .seconds(1)) == 2
            && fixture.clock.sleepers(for: .seconds(15)) == 1 })
        task.cancel()
        await task.value
        try #require(await waitUntil { fixture.clock.sleepers(for: .seconds(1)) == 0
            && fixture.clock.sleepers(for: .seconds(15)) == 0 })
        #expect(await waitUntil {
            if case .terminated = fixture.island.updates.continuation.yield(.init(mode: .hidden, displayedActivity: nil)) {
                return true
            }
            return false
        })
        #expect(await waitUntil { await fixture.power.isTerminated() })
    }
}

private struct Fixture {
    let island = FakeMonitorIslandSnapshots()
    let metrics = FakeMonitorMetricsSource()
    let power = FakeMonitorPowerSource()
    let clock = FakeMonitorClock()
    let updates = SpyMonitorUpdates()

    func observe() async throws -> Task<Void, Never> {
        let useCase = DefaultObserveMonitorReadingsUseCase(observeIslandStateUseCase: island,
                                                           monitorMetricsSource: metrics, powerSourceMonitor: power,
                                                           screenLockSource: FakeScreenLockSource(), timeProvider: clock)
        let stream = try await useCase.execute()
        return Task { await updates.consume(stream) }
    }

    func expectInactive() async throws {
        try #require(await waitUntil { await updates.latest == .inactive })
    }

    func advance(_ seconds: Double, sleepers: Int = 1) async throws {
        try #require(await waitUntil { clock.sleepers(for: .seconds(1)) == sleepers })
        clock.advance(seconds, waking: .seconds(1))
    }

    func reading(where matches: @escaping @Sendable (MonitorReading) -> Bool) async throws -> MonitorReading {
        var result: MonitorReading?
        try #require(await waitUntil {
            result = await updates.latest?.reading
            return result.map(matches) ?? false
        })
        return try #require(result)
    }
}

private extension MonitorSessionUpdate {
    var sessionID: UInt64? {
        if case .active(let sessionID, _, _, _) = self { return sessionID }
        return nil
    }

    var mode: IslandMode? {
        if case .active(_, let mode, _, _) = self { return mode }
        return nil
    }

    var modeRevision: UInt64? {
        if case .active(_, _, _, let revision) = self { return revision }
        return nil
    }

    var reading: MonitorReading? {
        if case .active(_, _, let reading, _) = self { return reading }
        return nil
    }
}
