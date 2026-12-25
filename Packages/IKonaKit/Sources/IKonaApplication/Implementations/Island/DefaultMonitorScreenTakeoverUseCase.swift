import IKonaDomain

public struct DefaultMonitorScreenTakeoverUseCase: MonitorScreenTakeoverUseCase {
    /// How long a takeover must stay over before the island returns, so passing from Mission Control
    /// straight into a full-screen Space does not flash it.
    public static let revealDelay: Duration = .milliseconds(150)

    private let screenTakeoverSource: any ScreenTakeoverSource
    private let islandStateStore: IslandStateStore
    private let timeProvider: any TimeProvider

    public init(
        screenTakeoverSource: any ScreenTakeoverSource,
        islandStateStore: IslandStateStore,
        timeProvider: any TimeProvider
    ) {
        self.screenTakeoverSource = screenTakeoverSource
        self.islandStateStore = islandStateStore
        self.timeProvider = timeProvider
    }

    public func execute(_ command: Void) async throws {
        let takeovers = await screenTakeoverSource.takeovers()
        var isConcealed = false
        var revealTask: Task<Void, Never>?
        // Identifies the latest reveal, so one queued by a timer cancelled after it fired is ignored.
        var revealToken: UInt64 = 0
        let (events, continuation) = AsyncStream.makeStream(of: Event.self)
        let takeoverTask = Task {
            for await takeover in takeovers { continuation.yield(.takeover(takeover)) }
        }

        func cancelReveal() {
            revealTask?.cancel()
            revealTask = nil
            revealToken &+= 1
        }

        func scheduleReveal() {
            cancelReveal()
            let token = revealToken
            let timeProvider = timeProvider
            revealTask = Task {
                do {
                    try await timeProvider.sleep(for: Self.revealDelay)
                    continuation.yield(.revealDue(token))
                } catch {}
            }
        }

        do {
            try await withTaskCancellationHandler {
                for await event in events {
                    try Task.checkCancellation()
                    switch event {
                    case .takeover(let takeover) where takeover.isActive:
                        cancelReveal()
                        guard !isConcealed else { continue }
                        isConcealed = true
                        await islandStateStore.conceal()
                    case .takeover:
                        guard isConcealed, revealTask == nil else { continue }
                        scheduleReveal()
                    case .revealDue(let token):
                        guard token == revealToken, isConcealed else { continue }
                        revealTask = nil
                        isConcealed = false
                        await islandStateStore.reveal()
                    }
                }
            } onCancel: {
                continuation.finish()
            }
            try Task.checkCancellation()
        } catch {
            takeoverTask.cancel()
            cancelReveal()
            continuation.finish()
            // Without monitoring nothing would bring the island back.
            if isConcealed { await islandStateStore.reveal() }
            throw error
        }
    }

    private enum Event: Sendable {
        case takeover(ScreenTakeover)
        case revealDue(UInt64)
    }
}
