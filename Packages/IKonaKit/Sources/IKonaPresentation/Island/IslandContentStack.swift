import IKonaDomain
import SwiftUI

/// The content inside the outline: each activity's compact row and expanded card, and the home content.
struct IslandContentStack: View {
    let contentRegistry: IslandContentRegistry
    let viewModel: IslandViewModel
    @Binding var widgetSwap: IslandWidgetSwap
    let layout: IslandLayout
    /// The mode the island draws.
    let mode: IslandMode
    /// The extra compact room open now.
    let extent: IslandCompactExtent
    /// Another activity, or none, is about to replace the drawn one.
    let isHeld: Bool
    let isMonitorPinned: Bool
    var pull: IslandPullViewModel?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where hidden shared elements stay: the last mode that showed content.
    @State private var lastDrawnMode = IslandMode.compact

    /// A card drawing in with the outline must not show its compact row on the way.
    private var contentMode: IslandMode { widgetSwap.handoff == .collapse ? .hidden : mode }

    private var sharedContentMode: IslandMode {
        IslandSharedElementPlacement.contentMode(contentMode, lastDrawnMode: lastDrawnMode, isHeld: isHeld)
    }

    /// Keep the Monitor compact clip outside the transition; other content retains the shared swap.
    var body: some View {
        let activity = widgetSwap.activity
        let showsHome = contentRegistry.showsHome(for: activity)
        // An alert takes the island over whatever a pull has opened.
        let isAlert = activity?.alertStyle != nil
        let isCovered = !isAlert && pull?.isPageShown == true
        let baseLayer = isAlert ? .shown : pull?.base ?? .shown
        ZStack(alignment: .top) {
            ZStack(alignment: .top) {
                if let activity, activity.kind == .monitor {
                    compactLayer(provider: contentRegistry.provider(for: .monitor), activity: activity)
                        .id(activity.id)
                        .transition(activitySwapTransition)
                }
            }
            .modifier(swapVisibility)
            .modifier(IslandMonitorCompactClearance(notchWidth: layout.notchWidth, notchHeight: layout.compactSize.height))
            ZStack(alignment: .top) {
                if let activity {
                    let provider = contentRegistry.provider(for: activity.kind)
                    ZStack(alignment: .top) {
                        if activity.kind != .monitor {
                            compactLayer(provider: provider, activity: activity)
                        }
                        if !showsHome {
                            IslandExpandedLayer(content: provider.expanded(for: activity, actions: actions(for: activity)),
                                                layout: layout, mode: contentMode,
                                                surroundsNotch: provider.expandedContentSurroundsNotch, isHeld: isHeld,
                                                pullLayer: baseLayer, isCovered: isCovered)
                        }
                    }
                    .id(activity.id)
                    .transition(activitySwapTransition)
                }
                if showsHome, let home = contentRegistry.home {
                    IslandExpandedLayer(content: home.home(), layout: layout, mode: contentMode, surroundsNotch: true,
                                        isHeld: isHeld, pullLayer: baseLayer, isCovered: isCovered)
                        .transition(activitySwapTransition)
                }
            }
            .environment(\.islandHostsSharedElements, true)
            .overlayPreferenceValue(IslandSharedElementSlotsKey.self, alignment: .top) { slots in
                if let kind = contentRegistry.sharedElementKind(for: activity) {
                    IslandSharedElementLayer(
                        provider: contentRegistry.provider(for: kind), slots: slots, cardSize: layout.expandedSize,
                        contentMode: sharedContentMode, lastDrawnMode: lastDrawnMode, isHeld: isHeld,
                        hoverRegion: viewModel.hoverRegion
                    )
                    .islandPullLayer(sharedContentMode == .expanded ? baseLayer : .shown)
                    .id(kind)
                    .transition(activitySwapTransition)
                }
            }
            .modifier(swapVisibility)
            if !isAlert, let pull, pull.isPageMounted, let page = contentRegistry.pullPage(isHome: pull.pageIsHome) {
                IslandExpandedLayer(content: page, layout: layout, mode: contentMode, surroundsNotch: true, isHeld: isHeld,
                                    pullLayer: pull.page, isCovered: !pull.isPageShown)
                    .transition(activitySwapTransition)
            }
        }
        .environment(\.islandHasNotch, layout.hasNotch)
        .environment(\.islandOpening, pull?.opening)
        .onChange(of: sharedContentMode, initial: true) { _, mode in
            if mode != .hidden { lastDrawnMode = mode }
        }
    }

    private func compactLayer(provider: any IslandContentProvider, activity: IslandActivity) -> some View {
        IslandCompactLayer(
            provider: provider, activity: activity, layout: layout, mode: contentMode, extent: extent,
            hoverRegion: viewModel.hoverRegion,
            onExtentChange: { requested in
                var next = widgetSwap
                next.setPreferredExtent(requested, for: activity.id)
                let animation = extent == next.extent ? nil : IslandAnimation.compactExtentChange(
                    from: extent, to: next.extent, reduceMotion: reduceMotion
                )
                withAnimation(animation) { widgetSwap = next }
            },
            open: { Task { await viewModel.open(activityID: activity.id) } }
        )
    }

    private var activitySwapTransition: AnyTransition {
        mode == .compact && !reduceMotion ? .identity : IslandAnimation.contentSwap(reduceMotion: reduceMotion)
    }

    private var swapVisibility: IslandSwapVisibility {
        .init(openness: widgetSwap.isClosing || widgetSwap.isOnNotch ? 0 : 1, closing: widgetSwap.handoff,
              arrival: widgetSwap.arrival, reduceMotion: reduceMotion)
    }

    private func actions(for activity: IslandActivity) -> IslandContentActions {
        IslandContentActions(
            dismiss: { [viewModel] in Task { await viewModel.dismiss(activityID: activity.id) } },
            pin: { [viewModel] in Task { await viewModel.open(activityID: activity.id) } },
            isPinned: activity.kind == .monitor && isMonitorPinned
        )
    }
}

#if DEBUG
#Preview("Content — compact") {
    @Previewable @State var widgetSwap = IslandWidgetSwap()
    let layout = IslandPreviewSupport.notchedLayout
    IslandContentStack(
        contentRegistry: IslandContentRegistry(providers: [DemoIslandContentProvider()]),
        viewModel: IslandPreviewSupport.viewModel(mode: .compact, layout: layout), widgetSwap: $widgetSwap,
        layout: layout, mode: .compact, extent: .zero, isHeld: false, isMonitorPinned: false
    )
    .onAppear {
        widgetSwap.update(IslandPreviewSupport.demoActivity, mode: .compact, reduceMotion: false)
    }
    .frame(width: 380, height: 178, alignment: .top)
    .background(.black)
}
#endif
