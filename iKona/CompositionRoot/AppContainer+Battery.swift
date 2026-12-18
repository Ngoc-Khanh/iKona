import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain
import IKonaInfrastructure

extension AppContainer {
    struct BatteryUseCases {
        let monitorBatteryUseCase: any MonitorBatteryUseCase
        let observeBatteryNotificationUseCase: any ObserveBatteryNotificationUseCase
        let observeBatteryPreferencesUseCase: any ObserveBatteryPreferencesUseCase
        let updateBatteryPreferencesUseCase: any UpdateBatteryPreferencesUseCase

        init(
            powerSourceMonitor: any PowerSourceMonitor,
            alertSoundPlayer: any BatteryAlertSoundPlayer,
            timeProvider: any TimeProvider,
            island: AppContainer.IslandUseCases,
            userDefaults: sending UserDefaults
        ) {
            let repository = UserDefaultsBatteryPreferencesRepository(defaults: userDefaults)
            let store = BatteryNotificationStore()
            monitorBatteryUseCase = DefaultMonitorBatteryUseCase(
                powerSourceMonitor: powerSourceMonitor,
                alertSoundPlayer: alertSoundPlayer,
                preferencesRepository: repository,
                store: store,
                timeProvider: timeProvider,
                presentIslandActivityUseCase: island.presentIslandActivityUseCase,
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase
            )
            observeBatteryNotificationUseCase = DefaultObserveBatteryNotificationUseCase(store: store)
            observeBatteryPreferencesUseCase = DefaultObserveBatteryPreferencesUseCase(repository: repository)
            updateBatteryPreferencesUseCase = DefaultUpdateBatteryPreferencesUseCase(repository: repository)
        }
    }

    /// The real power source, or in a debug build launched with `IKONA_SIMULATE_BATTERY=1` a pretend
    /// battery that plugs in, runs low and turns on Low Power Mode every few seconds, for designing the
    /// notices.
    static func makeBatteryUseCases(timeProvider: any TimeProvider, island: IslandUseCases) -> BatteryUseCases {
        #if DEBUG
        if ProcessInfo.processInfo.environment["IKONA_SIMULATE_BATTERY"] == "1" {
            return BatteryUseCases(
                powerSourceMonitor: SimulatedPowerSourceMonitor(timeProvider: timeProvider),
                alertSoundPlayer: NSSoundBatteryAlertPlayer(),
                timeProvider: timeProvider,
                island: island,
                userDefaults: .standard
            )
        }
        #endif
        return BatteryUseCases(
            powerSourceMonitor: IOKitPowerSourceMonitor(),
            alertSoundPlayer: NSSoundBatteryAlertPlayer(),
            timeProvider: timeProvider,
            island: island,
            userDefaults: .standard
        )
    }
}
