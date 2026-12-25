import IKonaApplication
import IKonaDomain
import IKonaInfrastructure
import IKonaPresentation
import SwiftUI

/// The free build: the core features and nothing more.
@MainActor
final class FreeEdition: AppEdition {
    let container: AppContainer
    let islandAppearances: [IslandAppearance] = [.default]
    let aboutSupport = AboutSupport.donate
    let offersUpdateDownload = true
    let offersAllDisplays = false
    let lockScreenSettings: SettingsPaneAddition? = nil

    init() {
        let islandStateStore = IslandStateStore(arbiter: IslandArbiter())
        container = AppContainer(
            glassRenderer: nil, connectedDisplaySource: NSScreenConnectedDisplaySource(),
            primaryIslandStateStore: islandStateStore, islandActivityRouter: islandStateStore
        )
    }

    func contentProviders() -> [any IslandContentProvider] { [] }
    func settingsPanes() -> [SettingsPane] { [] }
    func menuBarItems() -> AnyView { AnyView(EmptyView()) }
    func startTasks(
        makeIslandSession: @escaping (AppContainer.IslandWindow) -> IslandWindowSession
    ) -> [Task<Void, Never>] { [] }
    func stop() {}
}
