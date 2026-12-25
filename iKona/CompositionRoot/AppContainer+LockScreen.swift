import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain

extension AppContainer {
    struct LockScreenUseCases {
        let monitorScreenLockUseCase: any MonitorScreenLockUseCase
        let observeScreenLockUseCase: any ObserveScreenLockUseCase
        let observeLockScreenPreferencesUseCase: any ObserveLockScreenPreferencesUseCase
        let updateLockScreenPreferencesUseCase: any UpdateLockScreenPreferencesUseCase

        init(
            screenLockSource: any ScreenLockSource,
            lockScreenPresenter: any IslandLockScreenPresenter,
            soundPlayer: any ScreenLockSoundPlayer,
            timeProvider: any TimeProvider,
            island: AppContainer.IslandUseCases,
            userDefaults: sending UserDefaults
        ) {
            let repository = UserDefaultsLockScreenPreferencesRepository(defaults: userDefaults)
            let store = LockScreenStore()
            monitorScreenLockUseCase = DefaultMonitorScreenLockUseCase(
                screenLockSource: screenLockSource,
                lockScreenPresenter: lockScreenPresenter,
                preferencesRepository: repository,
                store: store,
                soundPlayer: soundPlayer,
                timeProvider: timeProvider,
                presentIslandActivityUseCase: island.presentIslandActivityUseCase,
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase
            )
            observeScreenLockUseCase = DefaultObserveScreenLockUseCase(store: store)
            observeLockScreenPreferencesUseCase = DefaultObserveLockScreenPreferencesUseCase(repository: repository)
            updateLockScreenPreferencesUseCase = DefaultUpdateLockScreenPreferencesUseCase(repository: repository)
        }
    }
}
