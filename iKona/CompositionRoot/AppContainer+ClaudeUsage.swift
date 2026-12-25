import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain
import IKonaInfrastructure

extension AppContainer {
    /// The Claude Usage feature's use cases, sharing one store.
    struct ClaudeUsageUseCases {
        let monitorClaudeUsageUseCase: any MonitorClaudeUsageUseCase
        let refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase
        let observeClaudeUsageUseCase: any ObserveClaudeUsageUseCase
        let showClaudeUsageUseCase: any ShowClaudeUsageUseCase
        let observeClaudeUsagePreferencesUseCase: any ObserveClaudeUsagePreferencesUseCase
        let updateClaudeUsagePreferencesUseCase: any UpdateClaudeUsagePreferencesUseCase
        let loadClaudeMascotUseCase: any LoadClaudeMascotUseCase

        init(
            claudeUsageSource: any ClaudeUsageSource,
            claudeActivitySource: any ClaudeActivitySource,
            claudeMascotSource: any ClaudeMascotSource,
            timeProvider: any TimeProvider,
            island: IslandUseCases,
            // NSUserDefaults is thread-safe but is not marked Sendable in the SDK.
            userDefaults: sending UserDefaults
        ) {
            let store = ClaudeUsageStore()
            let preferencesRepository = UserDefaultsClaudeUsagePreferencesRepository(defaults: userDefaults)
            let refresh = DefaultRefreshClaudeUsageUseCase(
                store: store,
                claudeUsageSource: claudeUsageSource,
                refreshPolicy: ClaudeUsageRefreshPolicy(),
                timeProvider: timeProvider
            )
            refreshClaudeUsageUseCase = refresh
            monitorClaudeUsageUseCase = DefaultMonitorClaudeUsageUseCase(
                store: store,
                claudeUsagePreferencesRepository: preferencesRepository,
                claudeActivitySource: claudeActivitySource,
                refreshClaudeUsageUseCase: refresh,
                refreshPolicy: ClaudeUsageRefreshPolicy(),
                alertPolicy: ClaudeUsageAlertPolicy(),
                timeProvider: timeProvider,
                presentIslandActivityUseCase: island.presentIslandActivityUseCase,
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase
            )
            observeClaudeUsageUseCase = DefaultObserveClaudeUsageUseCase(store: store)
            loadClaudeMascotUseCase = DefaultLoadClaudeMascotUseCase(claudeMascotSource: claudeMascotSource)
            showClaudeUsageUseCase = DefaultShowClaudeUsageUseCase(
                presentIslandActivityUseCase: island.presentIslandActivityUseCase,
                refreshClaudeUsageUseCase: refresh,
                timeProvider: timeProvider
            )
            observeClaudeUsagePreferencesUseCase = DefaultObserveClaudeUsagePreferencesUseCase(
                claudeUsagePreferencesRepository: preferencesRepository
            )
            updateClaudeUsagePreferencesUseCase = DefaultUpdateClaudeUsagePreferencesUseCase(
                claudeUsagePreferencesRepository: preferencesRepository,
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase
            )
        }
    }
}
