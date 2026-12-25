import IKonaDomain

public struct DefaultMonitorNowPlayingUseCase: MonitorNowPlayingUseCase {
    public static let activityID = "music.nowPlaying"
    /// How long a paused track stays on the island before it is dismissed, so a short pause does not
    /// swap it for other content. A higher-priority activity still outranks it at any time.
    public static let pausedLinger: Duration = .seconds(10)

    private let nowPlayingSource: any NowPlayingSource
    private let timeProvider: any TimeProvider
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        nowPlayingSource: any NowPlayingSource,
        timeProvider: any TimeProvider,
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.nowPlayingSource = nowPlayingSource
        self.timeProvider = timeProvider
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    /// Presents the activity when playback starts and only then, so position updates do not re-present
    /// it. A pause schedules a dismissal after `pausedLinger`; playback cancels it. `nil` dismisses at once.
    public func execute(_ command: Void) async throws {
        var isShown = false
        // Returns whether it dismissed the activity, so a cancelled one leaves `isShown` unchanged.
        var pendingDismissal: Task<Bool, Never>?
        defer { pendingDismissal?.cancel() }

        for await nowPlaying in await nowPlayingSource.nowPlayingChanges() {
            if let pending = pendingDismissal, nowPlaying?.isPlaying != false {
                // Cancel and await, so a dismissal already past its sleep is accounted for.
                pending.cancel()
                if await pending.value { isShown = false }
                pendingDismissal = nil
            }
            switch nowPlaying {
            case .some(let session) where session.isPlaying:
                guard !isShown else { continue }
                isShown = await present()
            case .some:
                guard isShown, pendingDismissal == nil else { continue }
                pendingDismissal = dismissAfterLinger()
            case .none:
                guard isShown else { continue }
                await dismiss()
                isShown = false
            }
        }
        try Task.checkCancellation()
        _ = await pendingDismissal?.value
    }

    /// Returns whether the activity is now on the island; a failure must not stop monitoring.
    private func present() async -> Bool {
        let activity = IslandActivity(
            id: Self.activityID,
            kind: .music,
            priority: .low,
            startedAt: timeProvider.now
        )
        do {
            try await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
            return true
        } catch {
            return false
        }
    }

    private func dismiss() async {
        try? await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: Self.activityID))
    }

    private func dismissAfterLinger() -> Task<Bool, Never> {
        Task { [timeProvider, dismissIslandActivityUseCase] in
            do {
                try await timeProvider.sleep(for: Self.pausedLinger)
                try await dismissIslandActivityUseCase.execute(
                    DismissIslandActivityCommand(activityID: Self.activityID, waitsForPointerExit: true)
                )
                return true
            } catch {
                return false
            }
        }
    }
}
