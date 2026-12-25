import IKonaDomain
import SwiftUI

/// What hangs outside the compact outline: the activity's own adornment and the aside droplet.
struct IslandAdornmentLayer: View {
    let contentRegistry: IslandContentRegistry
    let layout: IslandLayout
    /// The widget the island draws.
    let activity: IslandActivity?
    let isVisible: Bool
    /// The adornment is on its way back in and keeps the island on screen until it is.
    let isHolding: Bool
    let aside: IslandActivity?
    let asideInset: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            compactAdornment
            asideDroplet
        }
        .environment(\.islandDropletFit, IslandDropletFit(rowHeight: layout.compactSize.height, hasNotch: layout.hasNotch))
    }

    @ViewBuilder
    private var compactAdornment: some View {
        if let activity, contentRegistry.adornmentReserve(for: activity, in: layout) != nil {
            let provider = contentRegistry.provider(for: activity.kind)
            Color.clear.frame(height: layout.compactSize.height)
                .overlay(alignment: .leading) {
                    provider.compactAdornment(for: activity, edge: .leading)
                        .frame(width: 0)
                }
                .overlay(alignment: .trailing) {
                    provider.compactAdornment(for: activity, edge: .trailing)
                        .frame(width: 0)
                }
                .opacity(isVisible || isHolding ? 1 : 0)
                .environment(\.isIslandContentVisible, isVisible)
                .id(activity.id)
        }
    }

    /// Always in the tree, so the droplet can animate out and back.
    private var asideDroplet: some View {
        Color.clear.frame(height: layout.compactSize.height)
            .overlay(alignment: .trailing) {
                IslandAsideDropletView(activity: aside, contentRegistry: contentRegistry)
                    .frame(width: 0)
                    .offset(x: -asideInset)
            }
    }
}

#if DEBUG
#Preview("Beside the compact outline") {
    IslandAdornmentLayer(
        contentRegistry: IslandContentRegistry(providers: [DemoIslandContentProvider()]),
        layout: IslandPreviewSupport.notchedLayout, activity: IslandPreviewSupport.demoActivity,
        isVisible: true, isHolding: false, aside: nil, asideInset: 0
    )
    .frame(width: 296)
}
#endif
