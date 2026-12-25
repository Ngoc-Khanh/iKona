import SwiftUI

#if DEBUG
#Preview("Compact — notch") {
    IslandRootView(
        viewModel: IslandPreviewSupport.viewModel(mode: .compact, layout: IslandPreviewSupport.notchedLayout),
        contentRegistry: IslandContentRegistry(providers: [DemoIslandContentProvider()])
    )
    .frame(width: 420, height: 180)
}

#Preview("Expanded — notch") {
    IslandRootView(
        viewModel: IslandPreviewSupport.viewModel(mode: .expanded, layout: IslandPreviewSupport.notchedLayout),
        contentRegistry: IslandContentRegistry(providers: [DemoIslandContentProvider()])
    )
    .frame(width: 420, height: 180)
}

#Preview("Compact — floating, no provider") {
    IslandRootView(
        viewModel: IslandPreviewSupport.viewModel(mode: .compact, layout: IslandPreviewSupport.floatingLayout),
        contentRegistry: IslandContentRegistry(providers: [])
    )
    .frame(width: 420, height: 180)
}

#Preview("Expanded — home content") {
    IslandRootView(
        viewModel: IslandPreviewSupport.viewModel(
            mode: .expanded,
            layout: IslandPreviewSupport.notchedLayout,
            activity: nil
        ),
        contentRegistry: IslandContentRegistry(providers: [], home: IslandPreviewSupport.HomeContent())
    )
    .frame(width: 420, height: 180)
}

#Preview("Hidden") {
    IslandRootView(
        viewModel: IslandPreviewSupport.viewModel(
            mode: .hidden,
            layout: IslandPreviewSupport.notchedLayout,
            activity: nil
        ),
        contentRegistry: IslandContentRegistry(providers: [])
    )
    .frame(width: 420, height: 180)
}
#endif
