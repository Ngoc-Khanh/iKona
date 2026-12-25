import IKonaDomain
import IKonaApplication
#if DEBUG
import Foundation

/// Use case doubles that feed the Claude Usage `#Preview`s with fixed values.
enum ClaudeUsagePreviewSupport {
    static var normal: ClaudeUsageSnapshot { reading(session: 0.14, week: 0.75, model: 0.92) }
    static var exhausted: ClaudeUsageSnapshot { reading(session: 1, week: 0.97, model: 0.4) }
    static let notSignedIn = ClaudeUsageSnapshot(error: .notSignedIn)

    static func viewModel(_ snapshot: ClaudeUsageSnapshot) -> ClaudeUsageViewModel {
        ClaudeUsageViewModel(
            observeClaudeUsageUseCase: FixedClaudeUsageUseCase(snapshot: snapshot),
            refreshClaudeUsageUseCase: NoOpRefreshClaudeUsageUseCase(),
            observeIslandStateUseCase: ExpandedOnClaudeUsageUseCase(),
            loadClaudeMascotUseCase: NoArtworkClaudeMascotUseCase(),
            dismissIslandActivityUseCase: NoOpDismissIslandActivityUseCase()
        )
    }

    static func settingsViewModel() -> ClaudeUsageSettingsViewModel {
        ClaudeUsageSettingsViewModel(
            observeClaudeUsagePreferencesUseCase: EnabledClaudeUsagePreferencesUseCase(),
            updateClaudeUsagePreferencesUseCase: NoOpUpdateClaudeUsagePreferencesUseCase(),
            observeClaudeUsageUseCase: FixedClaudeUsageUseCase(snapshot: normal)
        )
    }

    private static func reading(session: Double, week: Double, model: Double) -> ClaudeUsageSnapshot {
        let now = Date()
        let limits = [
            ClaudeUsageLimit(window: .session, used: session, resetsAt: now.addingTimeInterval(8_100)),
            ClaudeUsageLimit(window: .week, used: week, resetsAt: now.addingTimeInterval(200_000)),
            ClaudeUsageLimit(window: .modelWeek("Fable"), used: model, resetsAt: nil),
        ]
        return ClaudeUsageSnapshot(usage: ClaudeUsage(limits: limits, readAt: now, plan: "pro"))
    }
}

private struct FixedClaudeUsageUseCase: ObserveClaudeUsageUseCase {
    let snapshot: ClaudeUsageSnapshot

    func execute(_ command: Void) async throws -> ObserveClaudeUsageResult {
        ObserveClaudeUsageResult(snapshots: AsyncStream { $0.yield(snapshot) })
    }
}

private struct NoOpRefreshClaudeUsageUseCase: RefreshClaudeUsageUseCase {
    func execute(_ command: RefreshClaudeUsageCommand) async throws {}
}

private struct ExpandedOnClaudeUsageUseCase: ObserveIslandStateUseCase {
    func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        let activity = IslandActivity(id: "preview", kind: .claudeUsage, priority: .normal, startedAt: .now)
        let snapshot = IslandSnapshot(mode: .expanded, displayedActivity: activity)
        return ObserveIslandStateResult(snapshots: AsyncStream { $0.yield(snapshot) })
    }
}

private struct NoArtworkClaudeMascotUseCase: LoadClaudeMascotUseCase {
    func execute(_ command: Void) async throws -> LoadClaudeMascotResult {
        LoadClaudeMascotResult(artwork: ClaudeMascotArtwork())
    }
}

private struct NoOpDismissIslandActivityUseCase: DismissIslandActivityUseCase {
    func execute(_ command: DismissIslandActivityCommand) async throws {}
}

private struct EnabledClaudeUsagePreferencesUseCase: ObserveClaudeUsagePreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveClaudeUsagePreferencesResult {
        let preferences = ClaudeUsagePreferences(isEnabled: true)
        return ObserveClaudeUsagePreferencesResult(preferences: AsyncStream { $0.yield(preferences) })
    }
}

private struct NoOpUpdateClaudeUsagePreferencesUseCase: UpdateClaudeUsagePreferencesUseCase {
    func execute(_ command: UpdateClaudeUsagePreferencesCommand) async throws {}
}
#endif
