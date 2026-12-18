import IKonaDomain
import IKonaPresentation
import SwiftUI

/// The free build: the core features, and the announced ones listed in Settings with a "Soon" badge.
@MainActor
final class FreeEdition: AppEdition {
    let islandAppearances: [IslandAppearance] = [.default]
    let aboutSupport = AboutSupport.donate
    let offersUpdateDownload = true
    func contentProviders() -> [any IslandContentProvider] { [] }
    func settingsPanes() -> [SettingsPane] {
        UpcomingFeature.all.map { feature in
            SettingsPane(
                id: feature.id, title: feature.title, icon: feature.icon, tint: feature.tint, group: feature.group,
                badge: .soon
            ) {
                UpcomingFeatureSettingsView(feature: feature)
            }
        }
    }
    func menuBarItems() -> AnyView { AnyView(EmptyView()) }
    func startTasks() -> [Task<Void, Never>] { [] }
    func stop() {}
}
