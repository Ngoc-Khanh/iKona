import IKonaApplication
import IKonaDomain
import Observation
import os

@Observable
public final class BatteryViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Battery")

    public private(set) var snapshot: BatteryNotificationSnapshot?
    /// The last notice shown, kept after it clears so the content stays drawn while the island closes.
    public private(set) var displayedSnapshot: BatteryNotificationSnapshot?

    private let observeBatteryNotificationUseCase: any ObserveBatteryNotificationUseCase
    private let openBatterySettingsUseCase: any OpenBatterySettingsUseCase

    public init(
        observeBatteryNotificationUseCase: any ObserveBatteryNotificationUseCase,
        openBatterySettingsUseCase: any OpenBatterySettingsUseCase
    ) {
        self.observeBatteryNotificationUseCase = observeBatteryNotificationUseCase
        self.openBatterySettingsUseCase = openBatterySettingsUseCase
    }

    /// Follows battery notices until the calling task is cancelled.
    public func observe() async {
        do {
            for await snapshot in try await observeBatteryNotificationUseCase.execute().snapshots {
                self.snapshot = snapshot
                if let snapshot { displayedSnapshot = snapshot }
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing battery notices failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func openSettings() async {
        do {
            try await openBatterySettingsUseCase.execute()
        } catch is CancellationError {
        } catch {
            Self.logger.error("Opening Battery settings failed: \(String(describing: error), privacy: .public)")
        }
    }
}
