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
        let openBatterySettingsUseCase: any OpenBatterySettingsUseCase

        init(
            powerSourceMonitor: any PowerSourceMonitor,
            alertSoundPlayer: any BatteryAlertSoundPlayer,
            settingsOpener: any BatterySettingsOpener,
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
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase,
                observeIslandStateUseCase: island.observeIslandStateUseCase(showing: .battery)
            )
            observeBatteryNotificationUseCase = DefaultObserveBatteryNotificationUseCase(store: store)
            observeBatteryPreferencesUseCase = DefaultObserveBatteryPreferencesUseCase(repository: repository)
            updateBatteryPreferencesUseCase = DefaultUpdateBatteryPreferencesUseCase(repository: repository)
            openBatterySettingsUseCase = DefaultOpenBatterySettingsUseCase(batterySettingsOpener: settingsOpener)
        }
    }

    /// The real power source, or in a debug build launched with `IKONA_SIMULATE_BATTERY=1` a pretend
    /// battery that plugs in, runs low and turns on Low Power Mode every few seconds, for designing the
    /// notices.
    static func makePowerSourceMonitor(timeProvider: any TimeProvider) -> any PowerSourceMonitor {
        #if DEBUG
        if ProcessInfo.processInfo.environment["IKONA_SIMULATE_BATTERY"] == "1" {
            return SimulatedPowerSourceMonitor(timeProvider: timeProvider)
        }
        #endif
        return IOKitPowerSourceMonitor()
    }
}
