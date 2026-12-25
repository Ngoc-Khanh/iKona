import IKonaDomain

public struct DefaultObserveMonitorReadingsUseCase: ObserveMonitorReadingsUseCase {
    private let observeIslandStateUseCase: any ObserveIslandStateUseCase
    private let monitorMetricsSource: any MonitorMetricsSource
    private let powerSourceMonitor: any PowerSourceMonitor
    private let screenLockSource: any ScreenLockSource
    private let timeProvider: any TimeProvider

    public init(
        observeIslandStateUseCase: any ObserveIslandStateUseCase,
        monitorMetricsSource: any MonitorMetricsSource,
        powerSourceMonitor: any PowerSourceMonitor,
        screenLockSource: any ScreenLockSource,
        timeProvider: any TimeProvider
    ) {
        self.observeIslandStateUseCase = observeIslandStateUseCase
        self.monitorMetricsSource = monitorMetricsSource
        self.powerSourceMonitor = powerSourceMonitor
        self.screenLockSource = screenLockSource
        self.timeProvider = timeProvider
    }

    public func execute(_ command: Void) async throws -> AsyncStream<MonitorSessionUpdate> {
        let snapshots = try await observeIslandStateUseCase.execute().snapshots
        let lockStates = await screenLockSource.lockStates()
        let (updates, continuation) = AsyncStream.makeStream(of: MonitorSessionUpdate.self,
                                                             bufferingPolicy: .bufferingNewest(1))
        let state = MonitorSessionState(monitorMetricsSource: monitorMetricsSource,
                                        powerSourceMonitor: powerSourceMonitor, timeProvider: timeProvider,
                                        continuation: continuation)
        let owner = Task {
            await withTaskGroup(of: Void.self) { group in
                group.addTask {
                    for await snapshot in snapshots {
                        guard !Task.isCancelled else { break }
                        await state.updateVisibility(snapshot)
                    }
                }
                group.addTask {
                    for await lockState in lockStates {
                        guard !Task.isCancelled else { break }
                        await state.updateLockState(lockState)
                    }
                }
                // Either source ending makes the sampling gate unreliable.
                _ = await group.next()
                group.cancelAll()
            }
            await state.finish()
        }
        continuation.onTermination = { _ in owner.cancel() }
        return updates
    }
}
