import Foundation
import IKonaDomain
import IKonaPresentation

/// Creates ViewModels with their use cases injected.
struct ViewModelFactory {
    let container: AppContainer
    let islandAppearances: [IslandAppearance]
    let offersAllDisplays: Bool

    func makeIslandViewModel(for window: AppContainer.IslandWindow) -> IslandViewModel {
        IslandViewModel(
            observeIslandStateUseCase: window.observeIslandStateUseCase,
            observeIslandLayoutUseCase: window.observeIslandLayoutUseCase,
            observeIslandHoverUseCase: window.observeIslandHoverUseCase,
            observeIslandPreferencesUseCase: container.island.observeIslandPreferencesUseCase,
            dismissIslandActivityUseCase: container.island.dismissIslandActivityUseCase,
            dismissIslandAlertsUseCase: container.island.dismissIslandAlertsUseCase,
            expandIslandUseCase: window.expandIslandUseCase,
            availableAppearances: Set(islandAppearances)
        )
    }

    func makeIslandPullViewModel(for window: AppContainer.IslandWindow) -> IslandPullViewModel {
        IslandPullViewModel(
            observeIslandPullUseCase: window.observeIslandPullUseCase,
            confirmIslandPullUseCase: container.island.confirmIslandPullUseCase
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
            observeAudioLevelsUseCase: container.music.observeAudioLevelsUseCase,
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
            observeConnectedDisplaysUseCase: container.island.observeConnectedDisplaysUseCase,
            availableAppearances: islandAppearances,
            offersAllDisplays: offersAllDisplays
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

    func makeClaudeUsageViewModel() -> ClaudeUsageViewModel {
        ClaudeUsageViewModel(
            observeClaudeUsageUseCase: container.claudeUsage.observeClaudeUsageUseCase,
            refreshClaudeUsageUseCase: container.claudeUsage.refreshClaudeUsageUseCase,
            observeIslandStateUseCase: container.island.observeIslandStateUseCase(showing: .claudeUsage),
            loadClaudeMascotUseCase: container.claudeUsage.loadClaudeMascotUseCase,
            dismissIslandActivityUseCase: container.island.dismissIslandActivityUseCase
        )
    }

    func makeClaudeUsageMenuViewModel() -> ClaudeUsageMenuViewModel {
        ClaudeUsageMenuViewModel(
            observeClaudeUsagePreferencesUseCase: container.claudeUsage.observeClaudeUsagePreferencesUseCase,
            showClaudeUsageUseCase: container.claudeUsage.showClaudeUsageUseCase
        )
    }

    func makeClaudeUsageSettingsViewModel() -> ClaudeUsageSettingsViewModel {
        ClaudeUsageSettingsViewModel(
            observeClaudeUsagePreferencesUseCase: container.claudeUsage.observeClaudeUsagePreferencesUseCase,
            updateClaudeUsagePreferencesUseCase: container.claudeUsage.updateClaudeUsagePreferencesUseCase,
            observeClaudeUsageUseCase: container.claudeUsage.observeClaudeUsageUseCase
        )
    }

    func makeBatteryViewModel() -> BatteryViewModel {
        BatteryViewModel(
            observeBatteryNotificationUseCase: container.battery.observeBatteryNotificationUseCase,
            openBatterySettingsUseCase: container.battery.openBatterySettingsUseCase
        )
    }

    func makeBatterySettingsViewModel() -> BatterySettingsViewModel {
        BatterySettingsViewModel(
            observeBatteryPreferencesUseCase: container.battery.observeBatteryPreferencesUseCase,
            updateBatteryPreferencesUseCase: container.battery.updateBatteryPreferencesUseCase
        )
    }

    func makeCalendarViewModel() -> CalendarViewModel {
        CalendarViewModel(
            observeUpcomingEventUseCase: container.calendar.observeUpcomingEventUseCase,
            observeCalendarPreferencesUseCase: container.calendar.observeCalendarPreferencesUseCase,
            openCalendarLinkUseCase: container.calendar.openCalendarLinkUseCase
        )
    }

    func makeCalendarPageViewModel() -> CalendarPageViewModel {
        CalendarPageViewModel(
            observeCalendarEventsUseCase: container.calendar.observeCalendarEventsUseCase,
            requestCalendarAccessUseCase: container.calendar.requestCalendarAccessUseCase,
            openCalendarLinkUseCase: container.calendar.openCalendarLinkUseCase
        )
    }

    func makeCalendarSettingsViewModel() -> CalendarSettingsViewModel {
        CalendarSettingsViewModel(
            observeCalendarPreferencesUseCase: container.calendar.observeCalendarPreferencesUseCase,
            updateCalendarPreferencesUseCase: container.calendar.updateCalendarPreferencesUseCase,
            observeEventCalendarsUseCase: container.calendar.observeEventCalendarsUseCase,
            requestCalendarAccessUseCase: container.calendar.requestCalendarAccessUseCase,
            openCalendarLinkUseCase: container.calendar.openCalendarLinkUseCase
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
