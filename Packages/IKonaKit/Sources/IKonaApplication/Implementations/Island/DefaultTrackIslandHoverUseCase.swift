import IKonaDomain

public struct DefaultTrackIslandHoverUseCase: TrackIslandHoverUseCase {
    private enum PointerEvent: Sendable {
        case pointer(IslandHoverRegion?)
        case click
    }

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
        var isInside = false
        var isHeld = false
        func cancelPendingExpand() async throws {
            pendingExpand?.cancel()
            try await pendingExpand?.value
            pendingExpand = nil
        }
        for await event in events {
            switch event {
            case .pointer(nil):
                await islandStateStore.setPointerInside(false)
                try await cancelPendingExpand()
                (isInside, isHeld) = (false, false)
                try await collapseIslandUseCase.execute()
            case .pointer(let region?):
                await islandStateStore.setPointerInside(true)
                let wasHeld = isHeld
                let isEntering = !isInside
                isInside = true
                isHeld = await holdsCompact(at: region)
                // Moving about inside must not restart the delay.
                guard isEntering || isHeld != wasHeld else { continue }
                try await cancelPendingExpand()
                // Read on each enter, so a change in Settings applies to the next hover.
                let preferences = await islandPreferencesRepository.load()
                if isEntering, preferences.playsHapticFeedback {
                    await hapticFeedbackPerformer.perform()
                }
                if preferences.expandsOnHover, !isHeld {
                    pendingExpand = makePendingExpand(after: preferences.hoverDelay)
                }
            case .click:
                try await cancelPendingExpand()
                try await expandIslandUseCase.execute(ExpandIslandCommand(trigger: .click))
            }
        }
        guard let pendingExpand else { return }
        try await withTaskCancellationHandler {
            try await pendingExpand.value
        } onCancel: {
            pendingExpand.cancel()
        }
    }

    private func holdsCompact(at region: IslandHoverRegion) async -> Bool {
        guard region != .center else { return false }
        let snapshot = await islandStateStore.currentSnapshot()
        return snapshot.mode == .compact && snapshot.displayedActivity?.holdsSideHover == true
    }

    /// Merges pointer changes and clicks into one stream that ends when both sources end.
    private func pointerEvents() async -> (AsyncStream<PointerEvent>, Task<Void, Never>) {
        let regionChanges = await islandPointerSource.pointerRegionChanges()
        let clicks = await islandPointerSource.clicks()
        let (events, continuation) = AsyncStream.makeStream(of: PointerEvent.self)
        let forwarding = Task {
            await withDiscardingTaskGroup { group in
                group.addTask {
                    for await region in regionChanges {
                        continuation.yield(.pointer(region))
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

    private func makePendingExpand(after delay: Duration) -> Task<Void, any Error> {
        Task { [timeProvider, expandIslandUseCase] in
            do {
                try await timeProvider.sleep(for: delay)
                try Task.checkCancellation()
                try await expandIslandUseCase.execute(ExpandIslandCommand(trigger: .hover))
            } catch is CancellationError {
                return
            }
        }
    }
}
