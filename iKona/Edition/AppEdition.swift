import IKonaDomain
import IKonaPresentation
import SwiftUI

/// The features one build adds to the free core. Built once by `AppDelegate`; wiring only, no logic.
@MainActor
protocol AppEdition: AnyObject {
    /// Expanded appearances this build can draw, in picker order, starting with `.default`.
    var islandAppearances: [IslandAppearance] { get }
    /// What the About pane shows under support: a donation link or the edition's own message.
    var aboutSupport: AboutSupport { get }
    /// Whether About's "Download" may point at the public DMG.
    var offersUpdateDownload: Bool { get }
    func contentProviders() -> [any IslandContentProvider]
    func settingsPanes() -> [SettingsPane]
    /// Menu bar items shown after the demo item.
    func menuBarItems() -> AnyView
    /// Long-running tasks; `AppDelegate` cancels them on quit.
    func startTasks() -> [Task<Void, Never>]
    func stop()
}
