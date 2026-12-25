import Foundation
import IKonaApplication
import IKonaDomain
import IKonaPresentation
import IKonaPresentationTestSupport
import Testing

@MainActor
@Suite("MonitorViewModel")
struct MonitorViewModelTests {
    @Test func detailsRequireExpandedAndBackReturnsToOverview() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        fixture.send(mode: .compact, reading: reading(at: 1))
        try #require(await eventually { fixture.model.reading != nil })
        fixture.model.select(.cpu)
        #expect(fixture.model.selectedMetric == nil)

        fixture.send(mode: .expanded, reading: reading(at: 2))
        try #require(await eventually { fixture.model.reading == reading(at: 2) })
        fixture.model.select(.memory)
        #expect(fixture.model.selectedMetric == .memory)
        fixture.model.back()
        #expect(fixture.model.selectedMetric == nil)
        fixture.model.select(.network)
        fixture.send(mode: .compact, reading: reading(at: 3))
        try #require(await eventually { fixture.model.selectedMetric == nil })

        fixture.updates.send(.inactive)
        try #require(await eventually { fixture.model.reading == nil })
        #expect(fixture.model.history.isEmpty)
        observation.cancel()
        await observation.value
        if case .terminated = fixture.updates.send(.inactive) {} else {
            Issue.record("Cancelling observation must terminate its stream")
        }
    }

    @Test func aNewSessionClearsSelectionAndHistoryEvenWithoutAnInactiveEvent() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        fixture.send(mode: .expanded, reading: reading(at: 1))
        try #require(await eventually { fixture.model.history.count == 1 })
        fixture.model.select(.cpu)

        // Newest-only observation may skip the intermediate inactive and initial active events.
        fixture.send(sessionID: 2, mode: .expanded, reading: reading(at: 2))
        try #require(await eventually { fixture.model.reading == reading(at: 2) })
        #expect(fixture.model.selectedMetric == nil)
        #expect(fixture.model.history == [reading(at: 2)])
    }

    @Test func historyTrimsBothCountAndElapsedTime() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        for index in 0...130 {
            let next = reading(at: Double(index) / 10, memorySequence: UInt64(index))
            fixture.send(reading: next)
            try #require(await eventually { fixture.model.reading == next })
        }
        #expect(fixture.model.history.count == 121)
        #expect(fixture.model.history.first?.sampledAt == date(1))
        fixture.send(reading: reading(at: 72))
        try #require(await eventually { fixture.model.reading == reading(at: 72) })
        #expect(fixture.model.history.first?.sampledAt == date(12))
        #expect(fixture.model.history.count == 12)
    }

    @Test func interleavedSystemAndNetworkRetainTheirFullWindow() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        let cpu = MonitorCPUUsage(busy: 0.5, user: 0.5, system: 0, idle: 0.5, nice: 0)
        let memory = MonitorMemory(totalBytes: 10, estimatedUsedBytes: 5, wiredBytes: nil, compressedBytes: nil)
        let rate = MonitorNetworkRate(downloadBytesPerSecond: 100, uploadBytesPerSecond: 20)
        for second in 1...62 {
            let systemDate = date(Double(second))
            let networkDate = systemDate.addingTimeInterval(0.25)
            let system = MonitorSampleStamp(sampledAt: systemDate, sequence: UInt64(second), segment: 0)
            let network = MonitorSampleStamp(sampledAt: networkDate, sequence: UInt64(second), segment: second == 62 ? 1 : 0)
            let systemUpdate = MonitorReading(sampledAt: systemDate, cpu: cpu, memory: memory, storage: nil, battery: nil,
                                              network: nil, cpuSample: system, memorySample: system)
            fixture.send(mode: .expanded, reading: systemUpdate)
            try #require(await eventually { fixture.model.reading == systemUpdate })
            let networkUpdate = MonitorReading(sampledAt: networkDate, cpu: cpu, memory: memory, storage: nil, battery: nil,
                                               network: second == 62 ? nil : rate, cpuSample: system,
                                               memorySample: system, networkSample: network)
            fixture.send(mode: .expanded, reading: networkUpdate)
            try #require(await eventually { fixture.model.reading == networkUpdate })
        }
        let history = fixture.model.history
        #expect(Set(history.compactMap { $0.cpuSample?.sequence }) == Set(3...62))
        #expect(Set(history.compactMap { $0.memorySample?.sequence }) == Set(3...62))
        #expect(Set(history.compactMap { $0.networkSample?.sequence }) == Set(2...62))
        #expect(history.contains { $0.networkSample?.sampledAt == date(2.25) && $0.network == rate })
        #expect(fixture.model.reading?.network == nil)
    }

    @Test func asynchronousUpdatesDoNotInventChartSamples() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        let cpu = MonitorSampleStamp(sampledAt: date(1), sequence: 1, segment: 0)
        let network = MonitorSampleStamp(sampledAt: date(2), sequence: 1, segment: 0)
        let first = reading(at: 1, cpuSample: cpu)
        fixture.send(mode: .expanded, reading: first)
        try #require(await eventually { fixture.model.reading == first })
        let initialHistory = fixture.model.history
        #expect(initialHistory.compactMap(\.cpuSample) == [cpu])
        #expect(initialHistory.compactMap(\.memorySample) == [first.memorySample].compactMap { $0 })

        let merged = reading(at: 1, battery: .init(level: 0.5, isOnPowerAdapter: false), cpuSample: cpu)
        fixture.send(mode: .expanded, reading: merged)
        try #require(await eventually { fixture.model.reading == merged })
        #expect(fixture.model.history == initialHistory)

        let networkUpdate = reading(at: 2, cpuSample: cpu, networkSample: network)
        fixture.send(mode: .expanded, reading: networkUpdate)
        try #require(await eventually { fixture.model.reading == networkUpdate })
        #expect(Set(fixture.model.history.compactMap(\.cpuSample)) == [cpu])
        #expect(Set(fixture.model.history.compactMap(\.networkSample)) == [network])
        fixture.send(mode: .compact, reading: reading(at: 2, cpuSample: cpu))
        try #require(await eventually { fixture.model.reading?.networkSample == nil })
        #expect(fixture.model.history.compactMap(\.networkSample) == [network])
        #expect(Set(fixture.model.history.compactMap(\.cpuSample)) == [cpu])
    }

    @Test func coalescedCollapseClearsDetailButPreservesHistory() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        let initial = reading(at: 1)
        fixture.send(mode: .expanded, reading: initial, modeRevision: 1)
        try #require(await eventually { fixture.model.history == [initial] })
        fixture.model.select(.cpu)
        try #require(fixture.model.selectedMetric == .cpu)

        let sameExpansion = reading(at: 2)
        fixture.send(mode: .expanded, reading: sameExpansion, modeRevision: 1)
        try #require(await eventually { fixture.model.reading == sameExpansion })
        #expect(fixture.model.selectedMetric == .cpu)

        // Simulate newest-only delivery: the intermediate compact update is absent.
        let reopened = reading(at: 3)
        fixture.send(mode: .expanded, reading: reopened, modeRevision: 3)
        try #require(await eventually { fixture.model.reading == reopened })
        #expect(fixture.model.selectedMetric == nil)
        #expect(fixture.model.history == [initial, sameExpansion, reopened])
    }

    @Test func reexpansionPreservesHistoryUntilAStampedNetworkSampleArrives() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        let stamp = MonitorSampleStamp(sampledAt: date(1), sequence: 1, segment: 0)
        let rate = MonitorNetworkRate(downloadBytesPerSecond: 100, uploadBytesPerSecond: 20)
        let initial = reading(at: 1, network: rate, networkSample: stamp)
        fixture.send(mode: .expanded, reading: initial)
        try #require(await eventually { fixture.model.reading == initial })

        let reopened = reading(at: 1, battery: .init(level: 0.5, isOnPowerAdapter: true))
        fixture.send(mode: .expanded, reading: reopened)
        try #require(await eventually { fixture.model.reading == reopened })
        #expect(fixture.model.reading?.network == nil)
        #expect(fixture.model.history.compactMap(\.network) == [rate])
        #expect(fixture.model.history.compactMap(\.networkSample) == [stamp])

        let baseline = MonitorSampleStamp(sampledAt: date(1), sequence: 2, segment: 1)
        let unavailable = reading(at: 1, networkSample: baseline)
        fixture.send(mode: .expanded, reading: unavailable)
        try #require(await eventually { fixture.model.reading == unavailable })
        #expect(fixture.model.reading?.network == nil)
        #expect(fixture.model.history.compactMap(\.network) == [rate])
        #expect(Set(fixture.model.history.compactMap(\.networkSample)) == [stamp, baseline])
    }

    @Test func historyExpiresCarriedSamplesUsingTheirOwnTimestamps() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        let cpu = MonitorCPUUsage(busy: 0.5, user: 0.5, system: 0, idle: 0.5, nice: 0)
        let memory = MonitorMemory(totalBytes: 10, estimatedUsedBytes: 5, wiredBytes: nil, compressedBytes: nil)
        let network = MonitorNetworkRate(downloadBytesPerSecond: 100, uploadBytesPerSecond: 20)
        let cpuStamp = MonitorSampleStamp(sampledAt: date(1), sequence: 1, segment: 0)
        let memoryStamp = MonitorSampleStamp(sampledAt: date(2), sequence: 1, segment: 0)
        let networkStamp = MonitorSampleStamp(sampledAt: date(61), sequence: 1, segment: 0)
        let boundary = MonitorReading(sampledAt: date(61), cpu: cpu, memory: memory, storage: nil, battery: nil,
                                      network: network, cpuSample: cpuStamp, memorySample: memoryStamp,
                                      networkSample: networkStamp)
        fixture.send(mode: .expanded, reading: boundary)
        try #require(await eventually { fixture.model.reading == boundary })
        #expect(fixture.model.history.compactMap(\.cpuSample) == [cpuStamp])

        // Only network advanced; both the old and new merged rows still carry stale system data.
        let newNetwork = MonitorSampleStamp(sampledAt: date(63), sequence: 2, segment: 0)
        let networkUpdate = MonitorReading(sampledAt: date(63), cpu: cpu, memory: memory, storage: nil, battery: nil,
                                           network: network, cpuSample: cpuStamp, memorySample: memoryStamp,
                                           networkSample: newNetwork)
        fixture.send(mode: .expanded, reading: networkUpdate)
        try #require(await eventually { fixture.model.reading == networkUpdate })
        #expect(fixture.model.history.allSatisfy { $0.cpuSample == nil && $0.memorySample == nil })
        #expect(Set(fixture.model.history.compactMap(\.networkSample)) == [networkStamp, newNetwork])

        // Now the system advances and network has stalled. Only history should discard the rate.
        let newSystem = MonitorSampleStamp(sampledAt: date(124), sequence: 2, segment: 1)
        let systemUpdate = MonitorReading(sampledAt: date(124), cpu: cpu, memory: memory, storage: nil, battery: nil,
                                          network: network, cpuSample: newSystem, memorySample: newSystem,
                                          networkSample: newNetwork)
        fixture.send(mode: .expanded, reading: systemUpdate)
        try #require(await eventually { fixture.model.reading == systemUpdate })
        #expect(fixture.model.history.compactMap(\.cpuSample) == [newSystem])
        #expect(fixture.model.history.allSatisfy { $0.networkSample == nil && $0.network == nil })
    }

    @Test func repeatedMenuOpenAndDismissWhilePreemptedUseTheRegisteredID() async throws {
        let fixture = Fixture()
        let observation = try await fixture.observe()
        defer { observation.cancel() }
        fixture.model.open()
        fixture.model.open()
        try #require(await eventually { await fixture.open.successes == 2 })
        fixture.send(reading: reading(at: 1))
        try #require(await eventually { fixture.model.reading != nil })
        fixture.updates.send(.inactive)
        try #require(await eventually { fixture.model.reading == nil })
        fixture.model.toggle()
        try #require(await eventually { await fixture.dismiss.dismissedIDs == [MonitorIslandActivity.id] })
    }

    @Test func aQuickDoubleToggleWaitsForTheOpenBeforeDismissing() async throws {
        let fixture = Fixture()
        await fixture.open.pauseNext()
        fixture.model.toggle()
        fixture.model.toggle()
        do {
            try #require(await eventually { await fixture.open.calls == 1 })
            #expect(await fixture.dismiss.dismissedIDs.isEmpty)
            await fixture.open.resume()
            try #require(await eventually { await fixture.dismiss.dismissedIDs == [MonitorIslandActivity.id] })
            #expect(await fixture.open.calls == 1)
        } catch {
            await fixture.open.resume()
            throw error
        }
    }

    @Test func failedOpenDoesNotClaimOwnershipForTheNextToggle() async throws {
        let fixture = Fixture()
        await fixture.open.rejectNext()
        fixture.model.toggle()
        fixture.model.toggle()
        try #require(await eventually { await fixture.open.successes == 1 })
        #expect(await fixture.open.calls == 2)
        #expect(await fixture.dismiss.dismissedIDs.isEmpty)
    }
}

@MainActor
private struct Fixture {
    let model: MonitorViewModel
    let updates = StubObserveMonitorReadingsUseCase()
    let open = SpyOpenMonitorUseCase()
    let dismiss = SpyDismissIslandActivityUseCase()

    init() {
        model = MonitorViewModel(openMonitorUseCase: open, observeMonitorReadingsUseCase: updates,
                                 dismissIslandActivityUseCase: dismiss)
    }

    func observe() async throws -> Task<Void, Never> {
        let task = Task { await model.observe() }
        do {
            try #require(await eventually { updates.subscriptions == 1 })
            return task
        } catch {
            task.cancel()
            throw error
        }
    }

    func send(sessionID: UInt64 = 1, mode: IslandMode = .compact, reading: MonitorReading, modeRevision: UInt64 = 0) {
        updates.send(.active(sessionID: sessionID, mode: mode, reading: reading, modeRevision: modeRevision))
    }
}

private func date(_ seconds: Double) -> Date { Date(timeIntervalSinceReferenceDate: seconds) }

private func reading(at seconds: Double, battery: BatteryStatus? = nil, network: MonitorNetworkRate? = nil,
                     cpuSample: MonitorSampleStamp? = nil, networkSample: MonitorSampleStamp? = nil,
                     memorySequence: UInt64? = nil) -> MonitorReading {
    let timestamp = date(seconds)
    return MonitorReading(sampledAt: timestamp, cpu: nil, memory: nil, storage: nil, battery: battery, network: network,
                          cpuSample: cpuSample, memorySample: .init(sampledAt: timestamp, sequence: memorySequence ?? UInt64(seconds * 2),
                                                                  segment: 0), networkSample: networkSample)
}
