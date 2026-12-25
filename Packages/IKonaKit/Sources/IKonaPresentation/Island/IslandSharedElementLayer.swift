import IKonaDomain
import SwiftUI

/// Draws one kind's shared elements over the compact and expanded layers. A change of mode moves each
/// from one slot to the other with the outline's animation, which the surface puts on the transaction.
struct IslandSharedElementLayer: View {
    let provider: any IslandContentProvider
    let slots: [IslandSharedElementSlotID: IslandSharedElementSlotFrame]
    /// The expanded card's size; a hidden expanded element draws in towards its top centre.
    let cardSize: IslandSize
    let contentMode: IslandMode
    let lastDrawnMode: IslandMode
    let isHeld: Bool
    let hoverRegion: IslandHoverRegion?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            ForEach(provider.sharedElements, id: \.self) { element in
                if let placement = IslandSharedElementPlacement.resolve(
                    compact: slots[.init(element: element, mode: .compact)],
                    expanded: slots[.init(element: element, mode: .expanded)],
                    contentMode: contentMode, lastDrawnMode: lastDrawnMode
                ) {
                    view(element, at: placement)
                        .id(IslandSharedElementPlacement.identity(of: placement.mode, reduceMotion: reduceMotion))
                        .transition(.opacity)
                }
            }
        }
        .frame(width: cardSize.width, height: cardSize.height, alignment: .top)
        // Clicks and hover belong to the content underneath.
        .allowsHitTesting(false)
    }

    private func view(_ element: IslandSharedElement, at placement: IslandSharedElementPlacement) -> some View {
        let frame = placement.slot.frame
        let isVisible = placement.isVisible
        let drawsIn = !isVisible && placement.mode == .expanded && !reduceMotion
        return provider.sharedElement(element)
            .environment(\.islandSharedElementMode, placement.mode)
            .environment(\.islandSharedElementSize, frame.size)
            .environment(\.islandSharedElementCornerRadius, placement.slot.cornerRadius)
            .environment(\.islandHoverRegion, isVisible && placement.mode == .compact ? hoverRegion : nil)
            .environment(\.isIslandContentVisible, isVisible)
            .frame(width: frame.width, height: frame.height)
            .offset(x: frame.midX, y: frame.minY)
            .frame(width: cardSize.width, height: cardSize.height, alignment: .top)
            .scaleEffect(drawsIn ? IslandAnimation.collapsedContentScale : 1, anchor: .top)
            .animation(IslandAnimation.expandedContent(
                isExpanded: isVisible, isHeld: isHeld && placement.mode == .expanded, reduceMotion: reduceMotion
            )) {
                $0.blur(radius: isVisible || reduceMotion ? 0 : IslandAnimation.contentBlurRadius)
                    .opacity(isVisible ? 1 : 0)
                    .offset(y: drawsIn ? IslandAnimation.collapsedContentOffset : 0)
            }
            .accessibilityHidden(!isVisible)
    }
}

#if DEBUG
#Preview("Shared elements — compact") {
    let slot = IslandSharedElementSlotFrame(frame: CGRect(x: -135, y: 9, width: 20, height: 20), cornerRadius: 5)
    IslandSharedElementLayer(
        provider: IslandSharedElementPreviewProvider(),
        slots: [.init(element: .init("demo"), mode: .compact): slot],
        cardSize: IslandSize(width: 380, height: 178), contentMode: .compact, lastDrawnMode: .compact,
        isHeld: false, hoverRegion: nil
    )
    .background(.black)
}

private struct IslandSharedElementPreviewProvider: IslandContentProvider {
    var kind: IslandActivityKind { .demo }
    var sharedElements: [IslandSharedElement] { [.init("demo")] }
    func sharedElement(_ element: IslandSharedElement) -> AnyView { AnyView(Circle().fill(.white)) }
    func compactLeading(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func compactTrailing(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView { AnyView(EmptyView()) }
}
#endif
