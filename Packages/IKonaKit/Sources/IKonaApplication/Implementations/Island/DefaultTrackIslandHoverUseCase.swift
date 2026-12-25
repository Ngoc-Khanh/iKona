import IKonaDomain

public struct DefaultTrackIslandHoverUseCase: TrackIslandHoverUseCase {
    private enum PointerEvent: Sendable {
        case pointer(IslandPointerUpdate)
        case click
    }

    /// How long an open island waits for a pointer that has left it.
    private static let collapseGrace = Duration.milliseconds(300)

    private let islandPointerSource: any IslandPointerSource
    private let islandPreferencesRepository: any IslandPreferencesRepository
    private let timeProvider: any TimeProvider
    private let hapticFeedbackPerformer: any HapticFeedbackPerformer
    private let expandIslandUseCase: any ExpandIslandUseCase
    private let collapseIslandUseCase: any CollapseIslandUseCase
    private let islandStateStore: IslandStateStore

    public init(
        islandPointerSource: any IslandPointerSource,
        islandPreferencesRepository: any IslandPreferencesRepository,
        timeProvider: any TimeProvider,
        hapticFeedbackPerformer: any HapticFeedbackPerformer,
        expandIslandUseCase: any ExpandIslandUseCase,
        collapseIslandUseCase: any CollapseIslandUseCase,
        islandStateStore: IslandStateStore
    ) {
        self.islandPointerSource = islandPointerSource
        self.islandPreferencesRepository = islandPreferencesRepository
        self.timeProvider = timeProvider
        self.hapticFeedbackPerformer = hapticFeedbackPerformer
        self.expandIslandUseCase = expandIslandUseCase
        self.collapseIslandUseCase = collapseIslandUseCase
        self.islandStateStore = islandStateStore
    }

    public func execute(_ command: Void) async throws {
        let (events, forwarding) = await pointerEvents()
        defer { forwarding.cancel() }
        var pendingExpand: Task<Void, any Error>?
        var pendingCollapse: Task<Void, any Error>?
        var isInside: Bool?
        var isHeld = false
        var awaitsPhysicalExit = false
        func cancelPendingExpand() async throws {
            pendingExpand?.cancel()
            try await pendingExpand?.value
            pendingExpand = nil
        }
        /// Whether the pointer came back before the island closed.
        func cancelPendingCollapse() async throws -> Bool {
            pendingCollapse?.cancel()
            try await pendingCollapse?.value
            pendingCollapse = nil
            return await islandStateStore.isAwaitingCollapse
        }
        for await event in events {
            switch event {
            case .pointer(let update):
                let isReturning = update.region != nil ? try await cancelPendingCollapse() : false
                let hoverRevision = await islandStateStore.setPointerInside(
                    update.region != nil, isFromMovement: update.isFromMovement
                )
                guard let region = update.region else {
                    let isExit = isInside != false
                    if isExit {
                        try await cancelPendingExpand()
                        (isInside, isHeld) = (false, false)
                    }
                    if !update.isFromMovement, update.waitsForMovementToCollapse {
                        awaitsPhysicalExit = true
                    } else if await islandStateStore.isAwaitingCollapse {
                        awaitsPhysicalExit = false
                        pendingCollapse = makePendingCollapse()
                    } else if isExit || (awaitsPhysicalExit && update.isFromMovement) {
                        awaitsPhysicalExit = false
                        try await collapseIslandUseCase.execute()
                    }
                    continue
                }
                awaitsPhysicalExit = false
                let wasHeld = isHeld
                let isEntering = isInside != true
                isInside = true
                isHeld = await holdsCompact(at: region)
                // Moving about inside must not restart the delay.
                guard isEntering || isHeld != wasHeld else { continue }
                try await cancelPendingExpand()
                // A concealed island has made way for what covers the screen: it neither answers nor opens.
                guard await !islandStateStore.currentSnapshot().isConcealed else { continue }
                // Read on each enter, so a change in Settings applies to the next hover.
                let preferences = await islandPreferencesRepository.load()
                if isEntering, !isReturning, preferences.playsHapticFeedback {
                    await hapticFeedbackPerformer.perform()
                }
                if preferences.expandsOnHover, !isHeld {
                    pendingExpand = makePendingExpand(after: preferences.hoverDelay, hoverRevision: hoverRevision)
                }
            case .click:
                try await cancelPendingExpand()
                try await expandIslandUseCase.execute(ExpandIslandCommand(trigger: .click))
            }
        }
        let pending = [pendingExpand, pendingCollapse].compactMap { $0 }
        try await withTaskCancellationHandler {
            for task in pending { try await task.value }
        } onCancel: {
            pending.forEach { $0.cancel() }
        }
    }

    private func holdsCompact(at region: IslandHoverRegion) async -> Bool {
        guard region != .center else { return false }
        let snapshot = await islandStateStore.currentSnapshot()
        return snapshot.mode == .compact && snapshot.displayedActivity?.holdsSideHover == true
    }

    /// Merges pointer changes and clicks into one stream that ends when both sources end.
    private func pointerEvents() async -> (AsyncStream<PointerEvent>, Task<Void, Never>) {
        let pointerUpdates = await islandPointerSource.pointerUpdates()
        let clicks = await islandPointerSource.clicks()
        let (events, continuation) = AsyncStream.makeStream(of: PointerEvent.self)
        let forwarding = Task {
            await withDiscardingTaskGroup { group in
                group.addTask {
                    for await update in pointerUpdates {
                        continuation.yield(.pointer(update))
                    }
                }
                group.addTask {
                    for await _ in clicks {
                        continuation.yield(.click)
                    }
                }
            }
            continuation.finish()
        }
        return (events, forwarding)
    }

    private func makePendingExpand(after delay: Duration, hoverRevision: UInt64) -> Task<Void, any Error> {
        Task { [timeProvider, expandIslandUseCase] in
            do {
                try await timeProvider.sleep(for: delay)
                try Task.checkCancellation()
                try await expandIslandUseCase.execute(ExpandIslandCommand(
                    trigger: .hover, expectedHoverRevision: hoverRevision
                ))
            } catch is CancellationError {
                return
            }
        }
    }

    private func makePendingCollapse() -> Task<Void, any Error> {
        Task { [timeProvider, collapseIslandUseCase] in
            do {
                try await timeProvider.sleep(for: Self.collapseGrace)
                try Task.checkCancellation()
                try await collapseIslandUseCase.execute()
            } catch is CancellationError {
                return
            }
        }
    }
}
