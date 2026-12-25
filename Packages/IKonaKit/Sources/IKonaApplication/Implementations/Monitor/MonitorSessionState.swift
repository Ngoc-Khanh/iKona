import Foundation
import IKonaDomain

/// Owns the workers and merged reading for a single subscription. No read is awaited by the actor's
/// snapshot path, so an old OS call cannot block an Island transition.
actor MonitorSessionState {
    private let monitorMetricsSource: any MonitorMetricsSource
    private let powerSourceMonitor: any PowerSourceMonitor
    private let timeProvider: any TimeProvider
    private let continuation: AsyncStream<MonitorSessionUpdate>.Continuation
    private let counterMath = MonitorCounterMath()

    private var snapshot: IslandSnapshot?
    private var lockState: ScreenLockState?
    private var sessionID: UInt64 = 0
    private var modeRevision: UInt64 = 0
    private var mode: IslandMode = .hidden
    private var lastUpdate: MonitorSessionUpdate?
    private var systemTask: Task<Void, Never>?
    private var batteryTask: Task<Void, Never>?
    private var networkTask: Task<Void, Never>?
    private var storageTask: Task<Void, Never>?

    private var cpuBaseline: (ticks: MonitorCPUTicks, date: Date)?
    private var networkBaseline: (bytes: [String: MonitorNetworkBytes], date: Date)?
    private var cpu: MonitorCPUUsage?
    private var memory: MonitorMemory?
    private var battery: BatteryStatus?
    private var storage: MonitorStorage?
    private var network: MonitorNetworkRate?
    private var cpuSample: MonitorSampleStamp?
    private var memorySample: MonitorSampleStamp?
    private var networkSample: MonitorSampleStamp?
    // Retain the series identity across collapses, but never expose its old value in compact mode.
    private var previousNetworkSample: MonitorSampleStamp?
    private var sampledAt: Date?

    init(monitorMetricsSource: any MonitorMetricsSource, powerSourceMonitor: any PowerSourceMonitor,
         timeProvider: any TimeProvider, continuation: AsyncStream<MonitorSessionUpdate>.Continuation) {
        self.monitorMetricsSource = monitorMetricsSource
        self.powerSourceMonitor = powerSourceMonitor
        self.timeProvider = timeProvider
        self.continuation = continuation
    }

    func updateVisibility(_ snapshot: IslandSnapshot) {
        self.snapshot = snapshot
        updateSampling()
    }

    func updateLockState(_ lockState: ScreenLockState) {
        self.lockState = lockState
        updateSampling()
    }

    private func updateSampling() {
        guard !Task.isCancelled else { return }
        guard lockState == .unlocked, let snapshot, !snapshot.isConcealed, snapshot.mode != .hidden,
              snapshot.displayedActivity?.id == MonitorIslandActivity.id,
              snapshot.displayedActivity?.kind == .monitor else {
            endSession()
            return
        }
        guard snapshot.mode != mode else { return }

        let startsSession = mode == .hidden
        mode = snapshot.mode
        modeRevision += 1
        if startsSession { sessionID += 1 }
        if mode != .expanded { endExpandedSampling() }
        publish()
        if startsSession { startSessionSampling() }
        if mode == .expanded { startExpandedSampling() }
    }

    func finish() {
        endSession()
        continuation.finish()
    }

    private func endSession() {
        if mode != .hidden {
            mode = .hidden
            systemTask?.cancel()
            systemTask = nil
            batteryTask?.cancel()
            batteryTask = nil
            endExpandedSampling()
            cpuBaseline = nil
            cpu = nil
            memory = nil
            battery = nil
            cpuSample = nil
            memorySample = nil
            previousNetworkSample = nil
            sampledAt = nil
        }
        publish()
    }

    private func endExpandedSampling() {
        networkTask?.cancel()
        networkTask = nil
        storageTask?.cancel()
        storageTask = nil
        networkBaseline = nil
        network = nil
        networkSample = nil
        storage = nil
    }

    private func startSessionSampling() {
        let id = sessionID
        let timeProvider = timeProvider
        let metrics = monitorMetricsSource
        let power = powerSourceMonitor
        systemTask = Task { [weak self] in
            while !Task.isCancelled {
                let counters = await metrics.readSystemCounters()
                guard !Task.isCancelled else { return }
                await self?.recordSystem(counters, at: timeProvider.now, sessionID: id)
                do { try await timeProvider.sleep(for: .seconds(1)) } catch { return }
            }
        }
        batteryTask = Task { [weak self] in
            guard !Task.isCancelled else { return }
            for await status in await power.statusChanges() {
                guard !Task.isCancelled else { return }
                await self?.recordBattery(status, sessionID: id)
            }
        }
    }

    private func startExpandedSampling() {
        let id = sessionID
        let revision = modeRevision
        let timeProvider = timeProvider
        let metrics = monitorMetricsSource
        networkTask = Task { [weak self] in
            while !Task.isCancelled {
                let bytes = await metrics.readNetworkCounters()
                guard !Task.isCancelled else { return }
                await self?.recordNetwork(bytes, at: timeProvider.now, sessionID: id, revision: revision)
                do { try await timeProvider.sleep(for: .seconds(1)) } catch { return }
            }
        }
        storageTask = Task { [weak self] in
            while !Task.isCancelled {
                let storage = await metrics.readStorage()
                guard !Task.isCancelled else { return }
                await self?.recordStorage(storage, sessionID: id, revision: revision)
                do { try await timeProvider.sleep(for: .seconds(15)) } catch { return }
            }
        }
    }

    private func accepts(sessionID: UInt64) -> Bool {
        !Task.isCancelled && mode != .hidden && self.sessionID == sessionID
    }

    private func accepts(sessionID: UInt64, revision: UInt64) -> Bool {
        accepts(sessionID: sessionID) && mode == .expanded && modeRevision == revision
    }

    private func recordSystem(_ counters: MonitorCounters, at date: Date, sessionID: UInt64) {
        guard accepts(sessionID: sessionID) else { return }
        cpu = nil
        if let previous = cpuBaseline, let ticks = counters.cpu, elapsed(from: previous.date, to: date) != nil {
            cpu = counterMath.cpuUsage(from: previous.ticks, to: ticks)
        }
        cpuBaseline = counters.cpu.map { ($0, date) }
        cpuSample = stamp(after: cpuSample, at: date, breaksSegment: cpu == nil)
        memory = counters.memory
        memorySample = stamp(after: memorySample, at: date, breaksSegment: memory?.estimatedUsedBytes == nil)
        sampledAt = date
        publish()
    }

    private func recordNetwork(_ bytes: [String: MonitorNetworkBytes]?, at date: Date,
                               sessionID: UInt64, revision: UInt64) {
        guard accepts(sessionID: sessionID, revision: revision) else { return }
        network = nil
        if let previous = networkBaseline, let elapsed = elapsed(from: previous.date, to: date) {
            network = counterMath.networkRate(from: previous.bytes, to: bytes, elapsed: elapsed)
        }
        networkBaseline = bytes.map { ($0, date) }
        let sample = stamp(after: previousNetworkSample, at: date, breaksSegment: network == nil)
        networkSample = sample
        previousNetworkSample = sample
        sampledAt = date
        publish()
    }

    private func recordBattery(_ status: BatteryStatus, sessionID: UInt64) {
        guard accepts(sessionID: sessionID) else { return }
        battery = status
        if sampledAt == nil { sampledAt = timeProvider.now }
        publish()
    }

    private func recordStorage(_ capacity: MonitorStorage?, sessionID: UInt64, revision: UInt64) {
        guard accepts(sessionID: sessionID, revision: revision) else { return }
        storage = capacity
        if sampledAt == nil, capacity != nil { sampledAt = timeProvider.now }
        publish()
    }

    private func elapsed(from previous: Date, to current: Date) -> Duration? {
        let seconds = current.timeIntervalSince(previous)
        guard seconds > 0, seconds <= 5 else { return nil }
        return .seconds(seconds)
    }

    private func stamp(after previous: MonitorSampleStamp?, at date: Date,
                       breaksSegment: Bool) -> MonitorSampleStamp {
        guard let previous else { return .init(sampledAt: date, sequence: 1, segment: 0) }
        let breaks = breaksSegment || elapsed(from: previous.sampledAt, to: date) == nil
        return .init(sampledAt: date, sequence: previous.sequence + 1,
                     segment: previous.segment + (breaks ? 1 : 0))
    }

    private func publish() {
        let update: MonitorSessionUpdate
        if mode == .hidden {
            update = .inactive
        } else {
            let reading = sampledAt.map {
                MonitorReading(sampledAt: $0, cpu: cpu, memory: memory, storage: storage, battery: battery,
                               network: network, cpuSample: cpuSample, memorySample: memorySample,
                               networkSample: networkSample)
            }
            update = .active(sessionID: sessionID, mode: mode, reading: reading, modeRevision: modeRevision)
        }
        guard update != lastUpdate else { return }
        lastUpdate = update
        continuation.yield(update)
    }
}
