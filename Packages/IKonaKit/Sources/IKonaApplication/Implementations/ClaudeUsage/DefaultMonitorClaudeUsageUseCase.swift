import IKonaDomain
import Foundation

public struct DefaultMonitorClaudeUsageUseCase: MonitorClaudeUsageUseCase {
    public static let alertDuration: Duration = .seconds(5)

    private let store: ClaudeUsageStore
    private let claudeUsagePreferencesRepository: any ClaudeUsagePreferencesRepository
    private let claudeActivitySource: any ClaudeActivitySource
    private let refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase
    private let refreshPolicy: ClaudeUsageRefreshPolicy
    private let alertPolicy: ClaudeUsageAlertPolicy
    private let timeProvider: any TimeProvider
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        store: ClaudeUsageStore,
        claudeUsagePreferencesRepository: any ClaudeUsagePreferencesRepository,
        claudeActivitySource: any ClaudeActivitySource,
        refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase,
        refreshPolicy: ClaudeUsageRefreshPolicy,
        alertPolicy: ClaudeUsageAlertPolicy,
        timeProvider: any TimeProvider,
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.store = store
        self.claudeUsagePreferencesRepository = claudeUsagePreferencesRepository
        self.claudeActivitySource = claudeActivitySource
        self.refreshClaudeUsageUseCase = refreshClaudeUsageUseCase
        self.refreshPolicy = refreshPolicy
        self.alertPolicy = alertPolicy
        self.timeProvider = timeProvider
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    public func execute(_ command: Void) async throws {
        var following: Task<Void, Never>?
        defer { following?.cancel() }
        for await preferences in await claudeUsagePreferencesRepository.changes() {
            // Only the pinned usage follows Claude Code on its own; unpinned, it waits to be asked for.
            let isStanding = preferences.isEnabled && preferences.isPinned
            if isStanding, following == nil {
                following = Task { await follow() }
            } else if !isStanding, let running = following {
                running.cancel()
                await running.value
                following = nil
                // A card the user opened stays until the feature is off.
                for id in ClaudeUsageActivityID.all where id != ClaudeUsageActivityID.manual || !preferences.isEnabled {
                    await dismiss(id)
                }
            }
        }
        try Task.checkCancellation()
        await following?.value
    }

    private func follow() async {
        await withDiscardingTaskGroup { group in
            for await date in await claudeActivitySource.activity() {
                await store.recordActivity(date)
                guard refreshPolicy.isInUse(lastActivity: date, now: timeProvider.now) else { continue }
                guard await store.beginUse() else { continue }
                group.addTask { await runWhileInUse() }
            }
        }
        await store.resetUse()
    }

    /// One period of use: the session activity, a reading on schedule, and an end after the idle window.
    private func runWhileInUse() async {
        await present(ClaudeUsageActivityID.session, priority: .background)
        do {
            while !Task.isCancelled {
                let now = timeProvider.now
                let policy = refreshPolicy
                let lastActivity = await store.lastActivity
                guard let lastActivity, policy.isInUse(lastActivity: lastActivity, now: now) else {
                    await dismiss(ClaudeUsageActivityID.session, waitsForPointerExit: true)
                    if await store.endUse(ifNot: { policy.isInUse(lastActivity: $0, now: now) }) { return }
                    await present(ClaudeUsageActivityID.session, priority: .background)
                    continue
                }
                try await refreshClaudeUsageUseCase.execute(RefreshClaudeUsageCommand(trigger: .periodic))
                try await raiseAlert()
                let delay = policy.delay(lastAttempt: await store.lastAttempt, now: timeProvider.now)
                let expiry = lastActivity.addingTimeInterval(ClaudeUsageRefreshPolicy.activityWindow)
                let wait = max(min(delay, expiry.timeIntervalSince(timeProvider.now)), 1)
                try await timeProvider.sleep(for: .seconds(Int(wait.rounded(.up))))
            }
        } catch {
            // Cancelled: whoever cancelled dismisses.
        }
    }

    private func raiseAlert() async throws {
        guard let reading = await store.takeAlertCandidate(),
              alertPolicy.crosses(previous: reading.previous, current: reading.current) else { return }
        await present(ClaudeUsageActivityID.alert, priority: .high)
        try await timeProvider.sleep(for: Self.alertDuration)
        await dismiss(ClaudeUsageActivityID.alert, waitsForPointerExit: true)
    }

    /// A failure to reach the island must not stop monitoring.
    private func present(_ id: IslandActivity.ID, priority: ActivityPriority) async {
        let activity = IslandActivity(
            id: id, kind: .claudeUsage, priority: priority, startedAt: timeProvider.now, holdsSideHover: true,
            alertStyle: id == ClaudeUsageActivityID.alert ? .compact : nil
        )
        try? await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
    }

    private func dismiss(_ id: IslandActivity.ID, waitsForPointerExit: Bool = false) async {
        try? await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: id, waitsForPointerExit: waitsForPointerExit))
    }
}
