import IKonaDomain
import SwiftUI

/// The host's compact row, including the passive content below it when a provider asks for room.
struct IslandCompactLayer: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let provider: any IslandContentProvider
    let activity: IslandActivity
    let layout: IslandLayout
    let mode: IslandMode
    let extent: IslandCompactExtent
    let hoverRegion: IslandHoverRegion?
    let onExtentChange: @MainActor (IslandCompactExtent) -> Void
    let open: () -> Void

    var body: some View {
        let mode = self.mode
        let blur = reduceMotion ? 0 : IslandAnimation.contentBlurRadius
        let notchWidth = CGFloat(layout.notchWidth)
        let sideWidth = (CGFloat(layout.compactSize.width) - notchWidth) / 2
        let innerInset = layout.hasNotch ? 0 : IslandSpacing.pillInnerInset
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                // Sides keep their place beside the notch, drawing into the room beyond; `ZStack` keeps an empty side's width.
                ZStack { provider.compactLeading(for: activity) }
                    .environment(\.islandEntranceAnchor, .trailing)
                    .padding(.leading, IslandSpacing.compactInset)
                    .padding(.trailing, innerInset)
                    .frame(width: sideWidth)
                    .frame(width: sideWidth + extent.leading, alignment: .trailing)
                Color.clear.frame(width: notchWidth)
                ZStack { provider.compactTrailing(for: activity) }
                    .environment(\.islandEntranceAnchor, .leading)
                    .padding(.trailing, IslandSpacing.compactInset)
                    .padding(.leading, innerInset)
                    .frame(width: sideWidth)
                    .frame(width: sideWidth + extent.trailing, alignment: .leading)
            }
            .frame(height: layout.compactSize.height)
            provider.compactBottom(for: activity)
                .frame(maxWidth: .infinity)
                .frame(height: extent.bottom, alignment: .top)
        }
        .frame(
            width: layout.compactSize.width + extent.leading + extent.trailing,
            height: layout.compactSize.height + extent.bottom,
            alignment: .top
        )
        // Named before the scale, so shared element slots are measured where the row rests.
        .coordinateSpace(.named(IslandSharedElementSlotFrame.layerSpace))
        .onPreferenceChange(IslandCompactExtentKey.self) { extent in onExtentChange(extent) }
        .environment(\.islandHoverRegion, mode == .compact ? hoverRegion : nil)
        .scaleEffect(mode == .expanded && !reduceMotion ? 1.3 : 1, anchor: .top)
        .animation(IslandAnimation.contentReveal(appearing: mode == .compact, reduceMotion: reduceMotion)) {
            $0.blur(radius: mode == .compact ? 0 : blur)
                .opacity(mode == .compact ? 1 : 0)
        }
        // A click opens the island at once. Buttons inside the content win over this tap, so they never also
        // open it.
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .allowsHitTesting(mode == .compact)
        .accessibilityAction { open() }
        .accessibilityHidden(mode != .compact)
        .environment(\.isIslandContentVisible, mode == .compact)
    }
}

/// Mounted with the compact Monitor layer, outside its blur, not enabled on the animated surface.
struct IslandMonitorCompactClearance: ViewModifier {
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    @Environment(\.islandSurfaceTransform) private var transform

    func body(content: Content) -> some View {
        // The row and surface share a center before the surface is scaled and offset. Resolve the
        // screen-fixed hole against that transform, with no independently interpolated clip data.
        content.clipShape(NotchClearanceShape(
            width: notchWidth > 0 ? (notchWidth + 2 * IslandSpacing.monitorNotchClearance) / transform.horizontalScale : 0,
            height: notchHeight / max(transform.verticalScale, 0.01),
            centerOffset: transform.centerOffset
        ), style: FillStyle(eoFill: true))
    }

    private nonisolated struct NotchClearanceShape: Shape {
        let width: CGFloat
        let height: CGFloat
        let centerOffset: CGFloat

        func path(in rect: CGRect) -> Path {
            var path = Path(rect)
            let guarded = CGRect(x: rect.midX - centerOffset - width / 2, y: rect.minY,
                                 width: width, height: height).intersection(rect)
            if !guarded.isEmpty { path.addRect(guarded) }
            return path
        }
    }
}

#if DEBUG
#Preview("Compact island content") {
    let layout = IslandPreviewSupport.notchedLayout
    let viewModel = IslandPreviewSupport.viewModel(mode: .compact, layout: layout)
    IslandCompactLayer(
        provider: DemoIslandContentProvider(), activity: IslandPreviewSupport.demoActivity, layout: layout,
        mode: .compact, extent: .zero, hoverRegion: nil, onExtentChange: { _ in },
        open: { Task { await viewModel.open() } }
    )
    .preferredColorScheme(.dark)
}
#endif
