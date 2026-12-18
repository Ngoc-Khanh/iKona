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
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")
    private static let musicLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")
    private static let lockScreenLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "LockScreen")
    private static let batteryLogger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Battery")
    private static let paneIDs = [
        "general", "island", "music", "claude", "display", "sound", "battery", "airPods", "lockScreen", "about",
    ]

    private(set) lazy var container = AppContainer(glassRenderer: EditionFactory.makeGlassRenderer())
    private(set) lazy var edition = EditionFactory.makeEdition(container: container)
    private var factory: ViewModelFactory {
        ViewModelFactory(container: container, islandAppearances: edition.islandAppearances)
    }
    private(set) lazy var menuBarViewModel = factory.makeMenuBarViewModel()

    /// Built once on first use, when the Settings scene is created.
    private(set) lazy var settingsPanes: [SettingsPane] = {
        let factory = factory
        let generalViewModel = factory.makeGeneralSettingsViewModel()
        let islandViewModel = factory.makeIslandSettingsViewModel()
        let musicViewModel = factory.makeMusicSettingsViewModel()
        let batterySettingsViewModel = factory.makeBatterySettingsViewModel()
        let lockScreenSettingsViewModel = factory.makeLockScreenSettingsViewModel()
        let aboutViewModel = factory.makeAboutSettingsViewModel(
            support: edition.aboutSupport, offersDownload: edition.offersUpdateDownload
        )
        let freePanes = [
            SettingsPane(id: "general", title: GeneralSettingsView.title, icon: GeneralSettingsView.icon, tint: GeneralSettingsView.tint, group: .general) {
                GeneralSettingsView(viewModel: generalViewModel)
            },
            SettingsPane(id: "island", title: IslandSettingsView.title, icon: IslandSettingsView.icon, tint: IslandSettingsView.tint, group: .general) {
                IslandSettingsView(viewModel: islandViewModel)
            },
            SettingsPane(id: "music", title: MusicSettingsView.title, icon: MusicSettingsView.icon, tint: MusicSettingsView.tint, group: .activities) {
                MusicSettingsView(viewModel: musicViewModel)
            },
            SettingsPane(id: "battery", title: BatterySettingsView.title, icon: BatterySettingsView.icon, tint: BatterySettingsView.tint, group: .activities) {
                BatterySettingsView(viewModel: batterySettingsViewModel)
            },
            SettingsPane(id: "lockScreen", title: LockScreenSettingsView.title, icon: LockScreenSettingsView.icon, tint: LockScreenSettingsView.tint, group: .activities) {
                LockScreenSettingsView(viewModel: lockScreenSettingsViewModel)
            },
            SettingsPane(id: "about", title: AboutSettingsView.title, icon: AboutSettingsView.icon, tint: AboutSettingsView.tint, group: .about) {
                AboutSettingsView(viewModel: aboutViewModel)
            },
        ]
        return (freePanes + edition.settingsPanes()).sorted { Self.paneOrder(of: $0) < Self.paneOrder(of: $1) }
    }()

    private var islandTasks: [Task<Void, Never>] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let factory = factory
        let musicProvider = MusicIslandContentProvider(
            viewModel: factory.makeMusicViewModel(),
            outputViewModel: factory.makeMusicOutputViewModel(),
            mediaKeyViewModel: factory.makeMusicMediaKeyViewModel()
        )
        let lockScreenViewModel = factory.makeLockScreenViewModel()
        let batteryViewModel = factory.makeBatteryViewModel()
        var providers: [any IslandContentProvider] = [musicProvider]
        providers += edition.contentProviders()
        providers += [
            BatteryIslandContentProvider(viewModel: batteryViewModel),
            LockScreenIslandContentProvider(viewModel: lockScreenViewModel),
        ]
        #if DEBUG
        providers.append(DemoIslandContentProvider())
        #endif
        let islandViewModel = factory.makeIslandViewModel()
        let rootView = IslandRootView(
            viewModel: islandViewModel,
            contentRegistry: IslandContentRegistry(providers: providers, home: musicProvider),
            onBackdropFrameChange: { [weak window = container.islandWindowController] frame, opacity in
                window?.setBackdropFrame(frame, opacity: opacity)
            },
            onCompactExtentChange: { [weak window = container.islandWindowController] extent in
                window?.setCompactExtent(leading: extent.leading, trailing: extent.trailing, bottom: extent.bottom)
            },
            onExpandedSizeChange: { [weak window = container.islandWindowController] size in
                window?.setExpandedSize(size)
            }
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.sizingOptions = []
        container.islandWindowController.attach(contentView: hostingView) { [weak islandViewModel] isAvailable in
            islandViewModel?.setBackdropAvailable(isAvailable)
        }
        islandTasks = makeCoreTasks(islandViewModel: islandViewModel, batteryViewModel: batteryViewModel,
                                    lockScreenViewModel: lockScreenViewModel) + edition.startTasks()
    }

    private func makeCoreTasks(islandViewModel: IslandViewModel, batteryViewModel: BatteryViewModel,
                               lockScreenViewModel: LockScreenViewModel) -> [Task<Void, Never>] {
        let island = container.island
        let music = container.music
        let lockScreen = container.lockScreen
        let battery = container.battery
        return [
            Task { @MainActor [weak islandViewModel, weak window = container.islandWindowController] in
                for await appearance in Observations({ islandViewModel?.appearance ?? .default }) {
                    window?.setAppearance(appearance)
                }
            },
            Task {
                do { try await island.syncIslandWindowUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.logger.error("Island window sync stopped: \(String(describing: error), privacy: .public)") }
            },
            Task {
                do { try await island.trackIslandHoverUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.logger.error("Island hover tracking stopped: \(String(describing: error), privacy: .public)") }
            },
            Task {
                do { try await music.monitorNowPlayingUseCase.execute() }
                catch is CancellationError { return }
                catch { Self.musicLogger.error("Now playing monitoring stopped: \(String(describing: error), privacy: .public)") }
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
        islandTasks.forEach { $0.cancel() }
        edition.stop()
    }
}
