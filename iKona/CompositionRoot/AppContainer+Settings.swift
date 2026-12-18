import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain

extension AppContainer {
    /// The Settings feature's use cases: launch at login, language, relaunch, updates and the clipboard.
    struct SettingsUseCases {
        let getLaunchAtLoginUseCase: any GetLaunchAtLoginUseCase
        let setLaunchAtLoginUseCase: any SetLaunchAtLoginUseCase
        let openLoginItemsSettingsUseCase: any OpenLoginItemsSettingsUseCase
        let getAppLanguageUseCase: any GetAppLanguageUseCase
        let setAppLanguageUseCase: any SetAppLanguageUseCase
        let relaunchAppUseCase: any RelaunchAppUseCase
        let checkForUpdatesUseCase: any CheckForUpdatesUseCase
        let copyTextUseCase: any CopyTextUseCase

        // NSUserDefaults is thread-safe but is not marked Sendable in the SDK.
        init(
            loginItemService: any LoginItemService,
            appRelauncher: any AppRelauncher,
            releaseSource: any ReleaseSource,
            pasteboard: any Pasteboard,
            userDefaults: sending UserDefaults
        ) {
            let appLanguageRepository = UserDefaultsAppLanguageRepository(defaults: userDefaults)
            getLaunchAtLoginUseCase = DefaultGetLaunchAtLoginUseCase(loginItemService: loginItemService)
            setLaunchAtLoginUseCase = DefaultSetLaunchAtLoginUseCase(loginItemService: loginItemService)
            openLoginItemsSettingsUseCase = DefaultOpenLoginItemsSettingsUseCase(loginItemService: loginItemService)
            getAppLanguageUseCase = DefaultGetAppLanguageUseCase(appLanguageRepository: appLanguageRepository)
            setAppLanguageUseCase = DefaultSetAppLanguageUseCase(appLanguageRepository: appLanguageRepository)
            relaunchAppUseCase = DefaultRelaunchAppUseCase(appRelauncher: appRelauncher)
            checkForUpdatesUseCase = DefaultCheckForUpdatesUseCase(releaseSource: releaseSource)
            copyTextUseCase = DefaultCopyTextUseCase(pasteboard: pasteboard)
        }
    }
}
