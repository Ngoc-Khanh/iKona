import IKonaDomain
import IKonaPresentation
import SwiftUI

/// The features one build adds to the free core. Built once by `AppDelegate`; wiring only, no logic.
@MainActor
protocol AppEdition: AnyObject {
    /// Expanded appearances this build can draw, in picker order, starting with `.default`.
    var islandAppearances: [IslandAppearance] { get }
    func contentProviders() -> [any IslandContentProvider]
    func settingsPanes() -> [SettingsPane]
    /// Menu bar items shown after the demo item.
    func menuBarItems() -> AnyView
    /// Long-running tasks; `AppDelegate` cancels them on quit.
    func startTasks() -> [Task<Void, Never>]
    func stop()
}
