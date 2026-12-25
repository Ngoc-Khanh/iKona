import IKonaApplication
import IKonaDomain

#if DEBUG
@MainActor
enum BatteryPreviewSupport {
    static let charging = BatteryNotificationSnapshot(
        activityID: "preview", generation: 1, kind: .charging,
        status: BatteryStatus(level: 0.62, isOnPowerAdapter: true, isCharging: true, timeRemaining: .seconds(95 * 60))
    )
    static let timeToFull = BatteryNotificationSnapshot(
        activityID: "preview", generation: 1, kind: .timeToFull,
        status: BatteryStatus(level: 0.26, isOnPowerAdapter: true, isCharging: true, timeRemaining: .seconds(159 * 60))
    )
    static let lowBattery = BatteryNotificationSnapshot(
        activityID: "preview", generation: 1, kind: .lowBattery,
        status: BatteryStatus(level: 0.2, isOnPowerAdapter: false, timeRemaining: .seconds(40 * 60))
    )
    static let lowPowerMode = BatteryNotificationSnapshot(
        activityID: "preview", generation: 1, kind: .lowPowerMode,
        status: BatteryStatus(level: 0.2, isOnPowerAdapter: false, isLowPowerModeEnabled: true)
    )

    static func viewModel(_ snapshot: BatteryNotificationSnapshot) -> BatteryViewModel {
        BatteryViewModel(
            observeBatteryNotificationUseCase: PreviewNotificationUseCase(snapshot: snapshot),
            openBatterySettingsUseCase: PreviewOpenSettingsUseCase()
        )
    }

    static func settingsViewModel() -> BatterySettingsViewModel {
        BatterySettingsViewModel(
            observeBatteryPreferencesUseCase: PreviewPreferencesUseCase(),
            updateBatteryPreferencesUseCase: PreviewUpdateUseCase()
        )
    }
}

private struct PreviewNotificationUseCase: ObserveBatteryNotificationUseCase {
    let snapshot: BatteryNotificationSnapshot

    func execute(_ command: Void) async throws -> ObserveBatteryNotificationResult {
        ObserveBatteryNotificationResult(snapshots: AsyncStream { $0.yield(snapshot) })
    }
}

private struct PreviewPreferencesUseCase: ObserveBatteryPreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveBatteryPreferencesResult {
        ObserveBatteryPreferencesResult(preferences: AsyncStream { $0.yield(.default) })
    }
}

private struct PreviewOpenSettingsUseCase: OpenBatterySettingsUseCase {
    func execute(_ command: Void) async throws {}
}

private struct PreviewUpdateUseCase: UpdateBatteryPreferencesUseCase {
    func execute(_ command: UpdateBatteryPreferencesCommand) async throws {}
}
#endif
