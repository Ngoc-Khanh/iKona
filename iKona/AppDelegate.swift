import AppKit
import IKonaApplication
import IKonaDomain
import IKonaInfrastructure
import IKonaPresentation
import Observation
import SwiftUI
import os

/// AppKit lifecycle. Owns the Composition Root and the island's long-running tasks.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let musicLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")
    private static let lockScreenLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "LockScreen")
    private static let claudeUsageLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "ClaudeUsage")
    private static let calendarLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Calendar")
    private static let batteryLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Battery")
    private static let paneIDs = [
        "general", "island", "music", "calendar", "claude", "battery", "airPods", "lockScreen", "sound", "display", "translation",
        "about",
    ]

    private(set) lazy var edition = EditionFactory.makeEdition()
    private var container: AppContainer { edition.container }
    private var factory: ViewModelFactory {
        ViewModelFactory(
            container: container, islandAppearances: edition.islandAppearances, offersAllDisplays: edition.offersAllDisplays
        )
    }
    private(set) lazy var menuBarViewModel = factory.makeMenuBarViewModel()
    private lazy var claudeUsageMenuViewModel = factory.makeClaudeUsageMenuViewModel()

    var menuBarItems: AnyView {
        AnyView(Group {
            ClaudeUsageMenuItem(viewModel: claudeUsageMenuViewModel)
            edition.menuBarItems()
        })
    }

    /// Built once on first use, when the Settings scene is created.
    private(set) lazy var settingsPanes: [SettingsPane] = {
        let factory = factory
        let generalViewModel = factory.makeGeneralSettingsViewModel()
        let islandViewModel = factory.makeIslandSettingsViewModel()
        let musicViewModel = factory.makeMusicSettingsViewModel()
        let calendarSettingsViewModel = factory.makeCalendarSettingsViewModel()
        let claudeUsageSettingsViewModel = factory.makeClaudeUsageSettingsViewModel()
        let batterySettingsViewModel = factory.makeBatterySettingsViewModel()
        let lockScreenSettingsViewModel = factory.makeLockScreenSettingsViewModel()
        let lockScreenAddition = edition.lockScreenSettings
        let aboutViewModel = factory.makeAboutSettingsViewModel(
            support: edition.aboutSupport, offersDownload: edition.offersUpdateDownload
        )
        let freePanes = [
            SettingsPane(id: "general", title: GeneralSettingsView.title, icon: GeneralSettingsView.icon, tint: GeneralSettingsView.tint, group: .general) {
                GeneralSettingsView(viewModel: generalViewModel)
            },
            SettingsPane(
                id: "island", title: IslandSettingsView.title, icon: IslandSettingsView.icon, tint: IslandSettingsView.tint,
                group: .general, follow: islandViewModel.observe
            ) {
                IslandSettingsView(viewModel: islandViewModel)
            },
            SettingsPane(
                id: "music", title: MusicSettingsView.title, icon: MusicSettingsView.icon, tint: MusicSettingsView.tint,
                group: .onIsland,
                status: { musicViewModel.settingsStatus },
                follow: musicViewModel.observe
            ) {
                MusicSettingsView(viewModel: musicViewModel)
            },
            SettingsPane(
                id: "calendar", title: CalendarSettingsView.title, icon: CalendarSettingsView.icon, tint: CalendarSettingsView.tint,
                group: .onIsland,
                status: { calendarSettingsViewModel.settingsStatus },
                follow: calendarSettingsViewModel.observe
            ) {
                CalendarSettingsView(viewModel: calendarSettingsViewModel)
            },
            SettingsPane(
                id: "claude", title: ClaudeUsageSettingsView.title, icon: ClaudeUsageSettingsView.icon, tint: ClaudeUsageSettingsView.tint,
                group: .onIsland,
                status: { claudeUsageSettingsViewModel.settingsStatus },
                follow: claudeUsageSettingsViewModel.observe
            ) {
                ClaudeUsageSettingsView(viewModel: claudeUsageSettingsViewModel)
            },
            SettingsPane(
                id: "battery", title: BatterySettingsView.title, icon: BatterySettingsView.icon, tint: BatterySettingsView.tint,
                group: .notices,
                status: { batterySettingsViewModel.settingsStatus },
                follow: batterySettingsViewModel.observe
            ) {
                BatterySettingsView(viewModel: batterySettingsViewModel)
            },
            SettingsPane(
                id: "lockScreen", title: LockScreenSettingsView.title, icon: LockScreenSettingsView.icon, tint: LockScreenSettingsView.tint,
                group: .notices,
                status: { lockScreenSettingsViewModel.settingsStatus },
                follow: { await Self.follow(lockScreenSettingsViewModel, with: lockScreenAddition) }
            ) {
                LockScreenSettingsView(
                    viewModel: lockScreenSettingsViewModel,
                    featureSections: lockScreenAddition?.sections ?? AnyView(EmptyView())
                )
            },
            SettingsPane(id: "about", title: AboutSettingsView.title, icon: AboutSettingsView.icon, tint: AboutSettingsView.tint, group: .about) {
                AboutSettingsView(viewModel: aboutViewModel)
            },
        ]
        return (freePanes + edition.settingsPanes()).sorted { Self.paneOrder(of: $0) < Self.paneOrder(of: $1) }
    }()

    private var primaryIsland: IslandWindowSession?
    private var islandTasks: [Task<Void, Never>] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let factory = factory
        let lockScreenViewModel = factory.makeLockScreenViewModel()
        let lockScreenProvider = LockScreenIslandContentProvider(viewModel: lockScreenViewModel)
        container.islandWindowController.attachLockScreenContent { layout in
            let geometry = LockWindowLayout(layout)
            let host = NSHostingView(rootView: lockScreenProvider.lockScreenContent { geometry.value })
            host.sizingOptions = []
            return (host, { geometry.value = $0 })
        }
        let calendarViewModel = factory.makeCalendarViewModel()
        let batteryViewModel = factory.makeBatteryViewModel()
        let claudeUsageViewModel = factory.makeClaudeUsageViewModel()
        let batteryProvider = BatteryIslandContentProvider(viewModel: batteryViewModel)
        let makeIslandSession = { [edition] (window: AppContainer.IslandWindow) in
            // What one island opens or peeks at is its own; the readings are shared.
            let musicProvider = MusicIslandContentProvider(
                viewModel: factory.makeMusicViewModel(),
                outputViewModel: factory.makeMusicOutputViewModel(),
                mediaKeyViewModel: factory.makeMusicMediaKeyViewModel()
            )
            let calendarProvider = CalendarIslandContentProvider(
                viewModel: calendarViewModel, pageViewModel: factory.makeCalendarPageViewModel()
            )
            var providers: [any IslandContentProvider] = [
                musicProvider, ClaudeUsageIslandContentProvider(viewModel: claudeUsageViewModel),
            ]
            providers += edition.contentProviders()
            providers += [calendarProvider, batteryProvider, lockScreenProvider]
            #if DEBUG
            providers.append(DemoIslandContentProvider())
            #endif
            return IslandWindowSession(
                window: window, factory: factory,
                contentRegistry: IslandContentRegistry(providers: providers, home: musicProvider, pullPage: calendarProvider)
            )
        }
        primaryIsland = makeIslandSession(container.primaryIslandWindow)
        islandTasks = makeCoreTasks(batteryViewModel: batteryViewModel, lockScreenViewModel: lockScreenViewModel, calendarViewModel: calendarViewModel)
            + makeClaudeUsageTasks() + edition.startTasks(makeIslandSession: makeIslandSession)
    }

    private func makeClaudeUsageTasks() -> [Task<Void, Never>] {
        let shortcut = container.claudeUsageShortcut
        let menuViewModel = claudeUsageMenuViewModel
        return [
            Task { [claudeUsage = container.claudeUsage] in
                do { try await claudeUsage.monitorClaudeUsageUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.claudeUsageLogger.error("Claude usage monitoring stopped: \(String(describing: error), privacy: .public)") }
            },
            Task { await menuViewModel.observe() },
            Task {
                for await isEnabled in Observations({ menuViewModel.isEnabled }) {
                    if isEnabled {
                        shortcut.start { Task { await menuViewModel.showClaudeUsage() } }
                    } else {
                        shortcut.stop()
                    }
                }
            },
        ]
    }

    private func makeCoreTasks(batteryViewModel: BatteryViewModel, lockScreenViewModel: LockScreenViewModel,
                               calendarViewModel: CalendarViewModel) -> [Task<Void, Never>] {
        let music = container.music
        let lockScreen = container.lockScreen
        let battery = container.battery
        let calendar = container.calendar
        return [
            Task {
                do { try await music.monitorNowPlayingUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.musicLogger.error("Now playing monitoring stopped: \(String(describing: error), privacy: .public)") }
            },
            Task { await calendarViewModel.observe() },
            Task {
                do { try await calendar.monitorCalendarUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.calendarLogger.error("Calendar monitoring stopped: \(String(describing: error), privacy: .public)") }
            },
            Task { await batteryViewModel.observe() },
            Task {
                do { try await battery.monitorBatteryUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.batteryLogger.error("Battery monitoring stopped: \(String(describing: error), privacy: .public)") }
            },
            Task { await lockScreenViewModel.observe() },
            Task {
                do { try await lockScreen.monitorScreenLockUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.lockScreenLogger.error("Screen lock monitoring stopped: \(String(describing: error), privacy: .public)") }
            },
        ]
    }

    private static func follow(_ viewModel: LockScreenSettingsViewModel, with addition: SettingsPaneAddition?) async {
        await withDiscardingTaskGroup { group in
            group.addTask { await viewModel.observe() }
            if let addition { group.addTask { await addition.follow() } }
        }
    }

    private static func paneOrder(of pane: SettingsPane) -> Int {
        paneIDs.firstIndex(of: pane.id) ?? paneIDs.count
    }

    /// Brings the app and its Settings window in front of other apps.
    func activateApp() {
        NSApplication.shared.activate()
        Task { @MainActor in
            for _ in 0..<20 {
                let window = NSApplication.shared.windows.first { $0.isVisible && $0.styleMask.contains(.titled) }
                if let window {
                    window.orderFrontRegardless()
                    window.makeKey()
                    return
                }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    func quit() { NSApplication.shared.terminate(nil) }

    func applicationWillTerminate(_ notification: Notification) {
        container.claudeUsageShortcut.stop()
        primaryIsland?.cancel()
        islandTasks.forEach { $0.cancel() }
        edition.stop()
    }
}

/// Updates the indicator's geometry without replacing the hosting view or its unlock animation state.
@MainActor @Observable
private final class LockWindowLayout {
    var value: IslandLayout

    init(_ value: IslandLayout) { self.value = value }
}
