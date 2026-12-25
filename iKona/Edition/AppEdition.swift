import IKonaDomain
import IKonaPresentation
import SwiftUI

/// The features one build adds to the free core. Built once by `AppDelegate`; wiring only, no logic.
@MainActor
protocol AppEdition: AnyObject {
    /// The object graph every feature is built from.
    var container: AppContainer { get }
    /// Expanded appearances this build can draw, in picker order, starting with `.default`.
    var islandAppearances: [IslandAppearance] { get }
    /// What the About pane shows under support: a donation link or the edition's own message.
    var aboutSupport: AboutSupport { get }
    /// Whether About's "Download" may point at the public DMG.
    var offersUpdateDownload: Bool { get }
    /// Whether the island can be on every display at once.
    var offersAllDisplays: Bool { get }
    /// What this build adds to the Lock Screen pane.
    var lockScreenSettings: SettingsPaneAddition? { get }
    func contentProviders() -> [any IslandContentProvider]
    func settingsPanes() -> [SettingsPane]
    /// Menu bar items shown after the core ones.
    func menuBarItems() -> AnyView
    /// Long-running tasks; `AppDelegate` cancels them on quit.
    /// - Parameter makeIslandSession: puts the app's content on an island this build opens itself.
    func startTasks(
        makeIslandSession: @escaping (AppContainer.IslandWindow) -> IslandWindowSession
    ) -> [Task<Void, Never>]
    func stop()
}
