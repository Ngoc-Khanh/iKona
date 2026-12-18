import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain

extension AppContainer {
    /// The Island feature's use cases, sharing one `IslandStateStore` and one preferences repository.
    struct IslandUseCases {
        let presentIslandActivityUseCase: any PresentIslandActivityUseCase
        let dismissIslandActivityUseCase: any DismissIslandActivityUseCase
        let expandIslandUseCase: any ExpandIslandUseCase
        let observeIslandStateUseCase: any ObserveIslandStateUseCase
        let observeIslandLayoutUseCase: any ObserveIslandLayoutUseCase
        let observeIslandHoverUseCase: any ObserveIslandHoverUseCase
        let observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase
        let updateIslandPreferencesUseCase: any UpdateIslandPreferencesUseCase
        let syncIslandWindowUseCase: any SyncIslandWindowUseCase
        let trackIslandHoverUseCase: any TrackIslandHoverUseCase
        let showDemoIslandActivityUseCase: (any ShowDemoIslandActivityUseCase)?

        init(
            timeProvider: any TimeProvider,
            islandWindowPresenter: any IslandWindowPresenter,
            islandPointerSource: any IslandPointerSource,
            hapticFeedbackPerformer: any HapticFeedbackPerformer,
            // NSUserDefaults is thread-safe but is not marked Sendable in the SDK.
            userDefaults: sending UserDefaults
        ) {
            let islandPreferencesRepository = UserDefaultsIslandPreferencesRepository(defaults: userDefaults)
            observeIslandPreferencesUseCase = DefaultObserveIslandPreferencesUseCase(
                islandPreferencesRepository: islandPreferencesRepository
            )
            updateIslandPreferencesUseCase = DefaultUpdateIslandPreferencesUseCase(
                islandPreferencesRepository: islandPreferencesRepository
            )
            let islandStateStore = IslandStateStore(arbiter: IslandArbiter())
            let presentIslandActivityUseCase = DefaultPresentIslandActivityUseCase(islandStateStore: islandStateStore)
            self.presentIslandActivityUseCase = presentIslandActivityUseCase
            dismissIslandActivityUseCase = DefaultDismissIslandActivityUseCase(islandStateStore: islandStateStore)
            let expandIslandUseCase = DefaultExpandIslandUseCase(islandStateStore: islandStateStore)
            self.expandIslandUseCase = expandIslandUseCase
            observeIslandStateUseCase = DefaultObserveIslandStateUseCase(islandStateStore: islandStateStore)
            observeIslandLayoutUseCase = DefaultObserveIslandLayoutUseCase(
                islandWindowPresenter: islandWindowPresenter
            )
            observeIslandHoverUseCase = DefaultObserveIslandHoverUseCase(islandPointerSource: islandPointerSource)
            syncIslandWindowUseCase = DefaultSyncIslandWindowUseCase(
                islandStateStore: islandStateStore,
                islandWindowPresenter: islandWindowPresenter,
                islandPreferencesRepository: islandPreferencesRepository
            )
            trackIslandHoverUseCase = DefaultTrackIslandHoverUseCase(
                islandPointerSource: islandPointerSource,
                islandPreferencesRepository: islandPreferencesRepository,
                timeProvider: timeProvider,
                hapticFeedbackPerformer: hapticFeedbackPerformer,
                expandIslandUseCase: expandIslandUseCase,
                collapseIslandUseCase: DefaultCollapseIslandUseCase(islandStateStore: islandStateStore),
                islandStateStore: islandStateStore
            )
            #if DEBUG
            showDemoIslandActivityUseCase = DefaultShowDemoIslandActivityUseCase(
                presentIslandActivityUseCase: presentIslandActivityUseCase,
                timeProvider: timeProvider
            )
            #else
            showDemoIslandActivityUseCase = nil
            #endif
        }
    }
}
