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
    public private(set) var preferences = BatteryPreferences.default

    private let observeBatteryNotificationUseCase: any ObserveBatteryNotificationUseCase
    private let observeBatteryPreferencesUseCase: any ObserveBatteryPreferencesUseCase

    public init(
        observeBatteryNotificationUseCase: any ObserveBatteryNotificationUseCase,
        observeBatteryPreferencesUseCase: any ObserveBatteryPreferencesUseCase
    ) {
        self.observeBatteryNotificationUseCase = observeBatteryNotificationUseCase
        self.observeBatteryPreferencesUseCase = observeBatteryPreferencesUseCase
    }

    /// Follows battery notices and preferences until the calling task is cancelled.
    public func observe() async {
        async let preferencesObservation: Void = observePreferences()
        do {
            for await snapshot in try await observeBatteryNotificationUseCase.execute().snapshots {
                self.snapshot = snapshot
                if let snapshot { displayedSnapshot = snapshot }
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing battery notices failed: \(String(describing: error), privacy: .public)")
        }
        await preferencesObservation
    }

    private func observePreferences() async {
        do {
            for await value in try await observeBatteryPreferencesUseCase.execute().preferences {
                preferences = value
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing battery preferences failed: \(String(describing: error), privacy: .public)")
        }
    }
}
