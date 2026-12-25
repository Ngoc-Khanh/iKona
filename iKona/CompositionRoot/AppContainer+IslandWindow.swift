import IKonaApplication
import IKonaDomain
import IKonaInfrastructure

extension AppContainer {
    /// One island on one display: its window, its state and the use cases that belong to it alone.
    struct IslandWindow {
        let controller: IslandWindowController
        let islandStateStore: IslandStateStore
        let observeIslandStateUseCase: any ObserveIslandStateUseCase
        let observeIslandLayoutUseCase: any ObserveIslandLayoutUseCase
        let observeIslandHoverUseCase: any ObserveIslandHoverUseCase
        let observeIslandPullUseCase: any ObserveIslandPullUseCase
        let expandIslandUseCase: any ExpandIslandUseCase
        let syncIslandWindowUseCase: any SyncIslandWindowUseCase
        let trackIslandHoverUseCase: any TrackIslandHoverUseCase
        let monitorScreenTakeoverUseCase: any MonitorScreenTakeoverUseCase

        init(
            controller: IslandWindowController,
            islandStateStore: IslandStateStore,
            islandPreferencesRepository: any IslandPreferencesRepository,
            hapticFeedbackPerformer: any HapticFeedbackPerformer,
            screenLockSource: any ScreenLockSource,
            missionControl: DockLogMissionControlMonitor,
            timeProvider: any TimeProvider
        ) {
            self.controller = controller
            self.islandStateStore = islandStateStore
            let expandIslandUseCase = DefaultExpandIslandUseCase(islandStateStore: islandStateStore)
            self.expandIslandUseCase = expandIslandUseCase
            observeIslandStateUseCase = DefaultObserveIslandStateUseCase(islandStateStore: islandStateStore)
            observeIslandLayoutUseCase = DefaultObserveIslandLayoutUseCase(islandWindowPresenter: controller)
            observeIslandHoverUseCase = DefaultObserveIslandHoverUseCase(islandPointerSource: controller)
            observeIslandPullUseCase = DefaultObserveIslandPullUseCase(
                islandPullSource: ScrollWheelPullSource(island: controller)
            )
            syncIslandWindowUseCase = DefaultSyncIslandWindowUseCase(
                islandStateStore: islandStateStore,
                islandWindowPresenter: controller,
                islandPreferencesRepository: islandPreferencesRepository
            )
            trackIslandHoverUseCase = DefaultTrackIslandHoverUseCase(
                islandPointerSource: controller,
                islandPreferencesRepository: islandPreferencesRepository,
                timeProvider: timeProvider,
                hapticFeedbackPerformer: hapticFeedbackPerformer,
                expandIslandUseCase: expandIslandUseCase,
                collapseIslandUseCase: DefaultCollapseIslandUseCase(islandStateStore: islandStateStore),
                islandStateStore: islandStateStore
            )
            monitorScreenTakeoverUseCase = DefaultMonitorScreenTakeoverUseCase(
                screenTakeoverSource: SystemScreenTakeoverSource(
                    screenLockSource: screenLockSource, missionControl: missionControl,
                    islandDisplay: { [weak controller] in controller?.displayID }
                ),
                islandStateStore: islandStateStore,
                timeProvider: timeProvider
            )
        }
    }

    func makeIslandWindow(controller: IslandWindowController, islandStateStore: IslandStateStore) -> IslandWindow {
        IslandWindow(
            controller: controller, islandStateStore: islandStateStore,
            islandPreferencesRepository: island.islandPreferencesRepository,
            hapticFeedbackPerformer: hapticFeedbackPerformer, screenLockSource: screenLockSource,
            missionControl: missionControl, timeProvider: timeProvider
        )
    }
}
