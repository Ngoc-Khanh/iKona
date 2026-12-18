import Foundation
import IKonaDomain
import IKonaPresentation

/// Creates ViewModels with their use cases injected.
struct ViewModelFactory {
    let container: AppContainer
    let islandAppearances: [IslandAppearance]

    func makeIslandViewModel() -> IslandViewModel {
        IslandViewModel(
            observeIslandStateUseCase: container.island.observeIslandStateUseCase,
            observeIslandLayoutUseCase: container.island.observeIslandLayoutUseCase,
            observeIslandHoverUseCase: container.island.observeIslandHoverUseCase,
            observeIslandPreferencesUseCase: container.island.observeIslandPreferencesUseCase,
            dismissIslandActivityUseCase: container.island.dismissIslandActivityUseCase,
            expandIslandUseCase: container.island.expandIslandUseCase,
            availableAppearances: Set(islandAppearances)
        )
    }

    func makeMenuBarViewModel() -> MenuBarViewModel {
        MenuBarViewModel(
            showDemoIslandActivityUseCase: container.island.showDemoIslandActivityUseCase,
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        )
    }

    func makeMusicViewModel() -> MusicViewModel {
        MusicViewModel(
            observeNowPlayingUseCase: container.music.observeNowPlayingUseCase,
            sendPlaybackCommandUseCase: container.music.sendPlaybackCommandUseCase,
            observeMusicPreferencesUseCase: container.music.observeMusicPreferencesUseCase,
            openNowPlayingAppUseCase: container.music.openNowPlayingAppUseCase
        )
    }

    func makeMusicMediaKeyViewModel() -> MusicMediaKeyViewModel {
        MusicMediaKeyViewModel(
            observeMediaKeysUseCase: container.music.observeMediaKeysUseCase,
            observeMusicPreferencesUseCase: container.music.observeMusicPreferencesUseCase
        )
    }

    func makeMusicOutputViewModel() -> MusicOutputViewModel {
        MusicOutputViewModel(
            observeAudioOutputUseCase: container.music.observeAudioOutputUseCase,
            setOutputVolumeUseCase: container.music.setOutputVolumeUseCase,
            selectOutputDeviceUseCase: container.music.selectOutputDeviceUseCase
        )
    }

    func makeGeneralSettingsViewModel() -> GeneralSettingsViewModel {
        GeneralSettingsViewModel(
            getLaunchAtLoginUseCase: container.settings.getLaunchAtLoginUseCase,
            setLaunchAtLoginUseCase: container.settings.setLaunchAtLoginUseCase,
            openLoginItemsSettingsUseCase: container.settings.openLoginItemsSettingsUseCase,
            getAppLanguageUseCase: container.settings.getAppLanguageUseCase,
            setAppLanguageUseCase: container.settings.setAppLanguageUseCase,
            relaunchAppUseCase: container.settings.relaunchAppUseCase
        )
    }

    func makeAboutSettingsViewModel(support: AboutSupport, offersDownload: Bool) -> AboutSettingsViewModel {
        let bundle = Bundle.main
        let channel = (bundle.object(forInfoDictionaryKey: "IKonaReleaseChannel") as? String)
            .flatMap(ReleaseChannel.init(rawValue:)) ?? .stable
        return AboutSettingsViewModel(
            info: AboutInfo(
                version: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
                build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "",
                channel: channel, support: support, offersDownload: offersDownload
            ),
            checkForUpdatesUseCase: container.settings.checkForUpdatesUseCase,
            copyTextUseCase: container.settings.copyTextUseCase
        )
    }

    func makeIslandSettingsViewModel() -> IslandSettingsViewModel {
        IslandSettingsViewModel(
            observeIslandPreferencesUseCase: container.island.observeIslandPreferencesUseCase,
            updateIslandPreferencesUseCase: container.island.updateIslandPreferencesUseCase,
            availableAppearances: islandAppearances
        )
    }

    func makeMusicSettingsViewModel() -> MusicSettingsViewModel {
        MusicSettingsViewModel(
            observeMusicPreferencesUseCase: container.music.observeMusicPreferencesUseCase,
            updateMusicPreferencesUseCase: container.music.updateMusicPreferencesUseCase,
            observeMediaKeyAccessUseCase: container.music.observeMediaKeyAccessUseCase,
            requestMediaKeyAccessUseCase: container.music.requestMediaKeyAccessUseCase
        )
    }

    func makeBatteryViewModel() -> BatteryViewModel {
        BatteryViewModel(
            observeBatteryNotificationUseCase: container.battery.observeBatteryNotificationUseCase,
            observeBatteryPreferencesUseCase: container.battery.observeBatteryPreferencesUseCase
        )
    }

    func makeBatterySettingsViewModel() -> BatterySettingsViewModel {
        BatterySettingsViewModel(
            observeBatteryPreferencesUseCase: container.battery.observeBatteryPreferencesUseCase,
            updateBatteryPreferencesUseCase: container.battery.updateBatteryPreferencesUseCase
        )
    }

    func makeLockScreenViewModel() -> LockScreenViewModel {
        LockScreenViewModel(observeScreenLockUseCase: container.lockScreen.observeScreenLockUseCase)
    }

    func makeLockScreenSettingsViewModel() -> LockScreenSettingsViewModel {
        LockScreenSettingsViewModel(
            observeLockScreenPreferencesUseCase: container.lockScreen.observeLockScreenPreferencesUseCase,
            updateLockScreenPreferencesUseCase: container.lockScreen.updateLockScreenPreferencesUseCase
        )
    }
}
