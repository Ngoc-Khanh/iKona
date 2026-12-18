import Foundation
import IKonaDomain
import IKonaInfrastructure

/// The Composition Root: the only place that constructs adapters and use case implementations.
///
/// Holds the adapters shared by every feature. Each feature adds an `AppContainer+<Feature>.swift`
/// extension that builds its repositories and use cases. See docs/CONVENTIONS.md §Composition Root.
final class AppContainer {
    let timeProvider: any TimeProvider
    let islandWindowController: IslandWindowController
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
    let settings: SettingsUseCases
    let music: MusicUseCases
    let lockScreen: LockScreenUseCases
    let battery: BatteryUseCases

    init(glassRenderer: (any IslandGlassRenderer)?) {
        timeProvider = SystemTimeProvider()
        islandWindowController = IslandWindowController(
            geometry: IslandGeometry(), glassRenderer: glassRenderer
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
        island = IslandUseCases(
            timeProvider: timeProvider,
            islandWindowPresenter: islandWindowController,
            islandPointerSource: islandWindowController,
            hapticFeedbackPerformer: hapticFeedbackPerformer,
            userDefaults: .standard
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
            mediaKeySource: mediaKeySource,
            appActivator: appActivator,
            timeProvider: timeProvider,
            island: island,
            userDefaults: .standard
        )
        lockScreen = LockScreenUseCases(
            screenLockSource: DistributedNotificationScreenLockSource(),
            lockScreenPresenter: islandWindowController,
            timeProvider: timeProvider,
            island: island,
            userDefaults: .standard
        )
        battery = Self.makeBatteryUseCases(timeProvider: timeProvider, island: island)
    }
}
