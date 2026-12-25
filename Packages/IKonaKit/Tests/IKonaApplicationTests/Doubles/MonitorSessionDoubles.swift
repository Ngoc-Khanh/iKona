import Foundation
import IKonaApplication
import IKonaDomain
import Synchronization

struct FakeMonitorIslandSnapshots: ObserveIslandStateUseCase {
    let updates = AsyncStream<IslandSnapshot>.makeStream()

    func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        ObserveIslandStateResult(snapshots: updates.stream)
    }

    func show(_ mode: IslandMode, matchesMonitor: Bool = true, concealed: Bool = false) {
        let activity = IslandActivity(id: matchesMonitor ? MonitorIslandActivity.id : "other",
                                      kind: matchesMonitor ? .monitor : .music, priority: .normal,
                                      startedAt: Date(timeIntervalSinceReferenceDate: 0))
        updates.continuation.yield(.init(mode: mode, displayedActivity: activity, isConcealed: concealed))
    }
}

actor FakeMonitorPowerSource: PowerSourceMonitor {
    private var current: AsyncStream<BatteryStatus>.Continuation?
    private(set) var subscriptions = 0

    func statusChanges() async -> AsyncStream<BatteryStatus> {
        let (stream, continuation) = AsyncStream<BatteryStatus>.makeStream()
        current = continuation
        subscriptions += 1
        return stream
    }

    func send(_ status: BatteryStatus) { current?.yield(status) }

    func isTerminated() -> Bool {
        if case .terminated = current?.yield(.init(level: 0, isOnPowerAdapter: false)) { return true }
        return false
    }
}

final class FakeMonitorClock: TimeProvider {
    private let state = Mutex(State())

    var now: Date { state.withLock { $0.now } }

    func sleepers(for duration: Duration) -> Int {
        state.withLock { $0.sleepers.values.filter { $0.duration == duration }.count }
    }

    func sleep(for duration: Duration) async throws {
        let id = UUID()
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.sleepers[id] = nil }
        }
        state.withLock { $0.sleepers[id] = (duration, continuation) }
        var iterator = stream.makeAsyncIterator()
        _ = await iterator.next()
        try Task.checkCancellation()
    }

    // Advance wall time and wake only the workers this test is driving.
    func advance(_ seconds: Double, waking duration: Duration) {
        let sleepers = state.withLock { state in
            state.now = state.now.addingTimeInterval(seconds)
            return state.sleepers.values.filter { $0.duration == duration }.map(\.continuation)
        }
        for sleeper in sleepers { sleeper.finish() }
    }

    private struct State {
        var now = Date(timeIntervalSinceReferenceDate: 0)
        var sleepers: [UUID: (duration: Duration, continuation: AsyncStream<Void>.Continuation)] = [:]
    }
}

actor FakeMonitorMetricsSource: MonitorMetricsSource {
    private(set) var systemReads = 0
    private(set) var networkReads = 0
    private(set) var storageReads = 0
    private(set) var cancelledSystemReadReturned = false
    private(set) var cancelledStorageReadReturned = false
    private var holdSystem = false
    private var holdStorage = false
    private var systemGate: CheckedContinuation<MonitorCounters, Never>?
    private var storageGate: CheckedContinuation<MonitorStorage?, Never>?
    private var nextCPUAvailable = true

    func delayFirstSystemRead() { holdSystem = true }
    func delayFirstStorageRead() { holdStorage = true }
    func omitNextCPU() { nextCPUAvailable = false }

    func completeSystemRead() {
        systemGate?.resume(returning: .init(cpu: nil, memory: nil))
        systemGate = nil
    }

    func completeStorageRead() {
        storageGate?.resume(returning: Self.storage)
        storageGate = nil
    }

    func readSystemCounters() async -> MonitorCounters {
        systemReads += 1
        if holdSystem {
            holdSystem = false
            let result = await withCheckedContinuation { systemGate = $0 }
            cancelledSystemReadReturned = Task.isCancelled
            return result
        }
        let ticks = UInt64(systemReads * 10)
        let cpu = nextCPUAvailable ? MonitorCPUTicks(user: ticks, system: 0, idle: ticks, nice: 0) : nil
        nextCPUAvailable = true
        return MonitorCounters(cpu: cpu, memory: .init(totalBytes: 10, estimatedUsedBytes: 5,
                                                       wiredBytes: 2, compressedBytes: 1))
    }

    func readNetworkCounters() async -> [String: MonitorNetworkBytes]? {
        networkReads += 1
        return ["en0": .init(sent: UInt64(networkReads * 100), received: UInt64(networkReads * 200))]
    }

    func readStorage() async -> MonitorStorage? {
        storageReads += 1
        if holdStorage {
            holdStorage = false
            let result = await withCheckedContinuation { storageGate = $0 }
            cancelledStorageReadReturned = Task.isCancelled
            return result
        }
        return Self.storage
    }

    private static let storage = MonitorStorage(totalBytes: 100, freeBytes: 40)
}

actor SpyMonitorUpdates {
    private(set) var values: [MonitorSessionUpdate] = []
    var latest: MonitorSessionUpdate? { values.last }

    func consume(_ stream: AsyncStream<MonitorSessionUpdate>) async {
        for await value in stream { values.append(value) }
    }
}
