import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain
import IKonaInfrastructure
import IKonaPresentation

/// The Composition Root: the only place that constructs adapters and use case implementations.
///
/// Holds the adapters shared by every feature. Each feature adds an `AppContainer+<Feature>.swift`
/// extension that builds its repositories and use cases. See docs/CONVENTIONS.md §Composition Root.
final class AppContainer {
    let timeProvider: any TimeProvider
    let glassRenderer: (any IslandGlassRenderer)?
    /// The island that is always there. It is the one on the lock screen.
    let islandWindowController: IslandWindowController
    let screenLockSource: any ScreenLockSource
    let missionControl = DockLogMissionControlMonitor()
    /// Holds the windows that show above the lock screen.
    let lockScreenSpace = CGSLockScreenSpace()
    let connectedDisplaySource: any ConnectedDisplaySource
    let loginItemService: any LoginItemService
    let appRelauncher: any AppRelauncher
    let releaseSource: any ReleaseSource
    let pasteboard: any Pasteboard
    let nowPlayingSource: any NowPlayingSource
    let audioOutputSource: any AudioOutputSource
    let mediaKeySource: any MediaKeySource
    let hapticFeedbackPerformer: any HapticFeedbackPerformer
    let appActivator: any AppActivator
    let island: IslandUseCases
    private(set) lazy var primaryIslandWindow = makeIslandWindow(
        controller: islandWindowController, islandStateStore: primaryIslandStateStore
    )
    private let primaryIslandStateStore: IslandStateStore
    let settings: SettingsUseCases
    let music: MusicUseCases
    let lockScreen: LockScreenUseCases
    let battery: BatteryUseCases
    let calendar: CalendarUseCases
    let claudeUsage: ClaudeUsageUseCases
    let claudeUsageShortcut = CarbonClaudeUsageShortcut()

    /// - Parameter islandActivityRouter: where features' activities go. `primaryIslandStateStore` itself while there
    ///   is only that island.
    init(
        glassRenderer: (any IslandGlassRenderer)?,
        connectedDisplaySource: any ConnectedDisplaySource,
        primaryIslandStateStore: IslandStateStore,
        islandActivityRouter: any IslandActivityRouter
    ) {
        self.glassRenderer = glassRenderer
        self.connectedDisplaySource = connectedDisplaySource
        self.primaryIslandStateStore = primaryIslandStateStore
        timeProvider = SystemTimeProvider()
        islandWindowController = IslandWindowController(
            geometry: IslandGeometry(), glassRenderer: glassRenderer, lockScreenSpace: lockScreenSpace
        )
        loginItemService = SMAppServiceLoginItemService()
        appRelauncher = NSWorkspaceAppRelauncher()
        releaseSource = GitHubReleaseSource()
        pasteboard = NSPasteboardWriter()
        nowPlayingSource = AppleEventsNowPlayingSource(
            wrapping: MediaRemoteNowPlayingSource(frameworksURL: Bundle.main.privateFrameworksURL)
        )
        audioOutputSource = CoreAudioOutputSource()
        mediaKeySource = AppKitMediaKeySource()
        hapticFeedbackPerformer = AppKitHapticFeedbackPerformer()
        appActivator = NSWorkspaceAppActivator()
        screenLockSource = DistributedNotificationScreenLockSource()
        island = IslandUseCases(
            timeProvider: timeProvider,
            islandActivityRouter: islandActivityRouter,
            islandPreferencesRepository: UserDefaultsIslandPreferencesRepository(defaults: .standard),
            hapticFeedbackPerformer: hapticFeedbackPerformer,
            connectedDisplaySource: connectedDisplaySource
        )
        settings = SettingsUseCases(
            loginItemService: loginItemService,
            appRelauncher: appRelauncher,
            releaseSource: releaseSource,
            pasteboard: pasteboard,
            userDefaults: .standard
        )
        music = MusicUseCases(
            nowPlayingSource: nowPlayingSource,
            audioOutputSource: audioOutputSource,
            audioLevelSource: CoreAudioTapLevelSource(),
            mediaKeySource: mediaKeySource,
            appActivator: appActivator,
            timeProvider: timeProvider,
            island: island,
            userDefaults: .standard
        )
        lockScreen = LockScreenUseCases(
            screenLockSource: screenLockSource,
            lockScreenPresenter: islandWindowController,
            soundPlayer: NSSoundScreenLockPlayer(),
            timeProvider: timeProvider,
            island: island,
            userDefaults: .standard
        )
        let powerSourceMonitor = Self.makePowerSourceMonitor(timeProvider: timeProvider)
        battery = BatteryUseCases(powerSourceMonitor: powerSourceMonitor, alertSoundPlayer: NSSoundBatteryAlertPlayer(),
                                  settingsOpener: NSWorkspaceBatterySettingsOpener(),
                                  timeProvider: timeProvider, island: island, userDefaults: .standard)
        calendar = CalendarUseCases(calendarEventSource: Self.makeCalendarEventSource(timeProvider: timeProvider),
                                    calendarOpener: NSWorkspaceCalendarOpener(),
                                    timeProvider: timeProvider, island: island, userDefaults: .standard)
        claudeUsage = ClaudeUsageUseCases(
            claudeUsageSource: ClaudeCommandLineUsageSource(), claudeActivitySource: FSEventsClaudeActivitySource(),
            claudeMascotSource: ClaudeMascotArtworkSource(), timeProvider: timeProvider, island: island,
            userDefaults: .standard
        )
    }
}
