import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain

extension AppContainer {
    /// The Island feature's use cases that no single island owns: features present through one
    /// `IslandActivityRouter`. What belongs to one island is in `IslandWindow`.
    struct IslandUseCases {
        private let islandActivityRouter: any IslandActivityRouter
        let islandPreferencesRepository: any IslandPreferencesRepository
        let presentIslandActivityUseCase: any PresentIslandActivityUseCase
        let dismissIslandActivityUseCase: any DismissIslandActivityUseCase
        let dismissIslandAlertsUseCase: any DismissIslandAlertsUseCase
        let observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase
        let updateIslandPreferencesUseCase: any UpdateIslandPreferencesUseCase
        let observeConnectedDisplaysUseCase: any ObserveConnectedDisplaysUseCase
        let confirmIslandPullUseCase: any ConfirmIslandPullUseCase
        let showDemoIslandActivityUseCase: (any ShowDemoIslandActivityUseCase)?

        init(
            timeProvider: any TimeProvider,
            islandActivityRouter: any IslandActivityRouter,
            islandPreferencesRepository: any IslandPreferencesRepository,
            hapticFeedbackPerformer: any HapticFeedbackPerformer,
            connectedDisplaySource: any ConnectedDisplaySource
        ) {
            self.islandPreferencesRepository = islandPreferencesRepository
            self.islandActivityRouter = islandActivityRouter
            observeIslandPreferencesUseCase = DefaultObserveIslandPreferencesUseCase(
                islandPreferencesRepository: islandPreferencesRepository
            )
            updateIslandPreferencesUseCase = DefaultUpdateIslandPreferencesUseCase(
                islandPreferencesRepository: islandPreferencesRepository
            )
            observeConnectedDisplaysUseCase = DefaultObserveConnectedDisplaysUseCase(
                connectedDisplaySource: connectedDisplaySource
            )
            let presentIslandActivityUseCase = DefaultPresentIslandActivityUseCase(islandActivityRouter: islandActivityRouter)
            self.presentIslandActivityUseCase = presentIslandActivityUseCase
            dismissIslandActivityUseCase = DefaultDismissIslandActivityUseCase(islandActivityRouter: islandActivityRouter)
            dismissIslandAlertsUseCase = DefaultDismissIslandAlertsUseCase(islandActivityRouter: islandActivityRouter)
            confirmIslandPullUseCase = DefaultConfirmIslandPullUseCase(
                hapticFeedbackPerformer: hapticFeedbackPerformer,
                islandPreferencesRepository: islandPreferencesRepository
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

        /// The state of the island that shows a feature's own activities, wherever it is.
        func observeIslandStateUseCase(showing kind: IslandActivityKind) -> any ObserveIslandStateUseCase {
            DefaultObserveIslandStateUseCase(islandActivityRouter: islandActivityRouter, showing: kind)
        }
    }
}
