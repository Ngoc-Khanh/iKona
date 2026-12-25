import IKonaDomain
import SwiftUI

/// The compact island of the lock-only window. On a notch it opens out of the notch and closes back onto it;
/// on a floating pill, and with Reduce Motion, it fades in place.
struct LockScreenCompactIndicator: View {
    let viewModel: LockScreenViewModel
    let currentLayout: () -> IslandLayout
    /// Trails the view model, so a window that mounts with the lock already out still opens from the notch.
    @State private var isOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout = currentLayout()
        let fades = reduceMotion || !layout.hasNotch
        Group {
            if layout.hasNotch {
                island(layout, outline: IslandShape(topCornerRadius: IslandSpacing.compactTopCornerRadius,
                                                    bottomCornerRadius: IslandSpacing.compactBottomCornerRadius))
            } else {
                island(layout, outline: Capsule())
            }
        }
        .opacity(fades && !isOpen ? 0 : 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: viewModel.isPresented, initial: true) { _, isPresented in
            withAnimation(IslandAnimation.lockIndicator(presented: isPresented, fades: fades)) { isOpen = isPresented }
        }
    }

    private func island(_ layout: IslandLayout, outline: some Shape) -> some View {
        let isWide = isOpen || reduceMotion || !layout.hasNotch
        return icon(layout)
            .frame(width: layout.compactSize.width, height: layout.compactSize.height, alignment: .leading)
            // Centred, so the icon keeps its place beside the notch while the outline moves over it.
            .frame(width: isWide ? layout.compactSize.width : layout.notchWidth)
            .background { outline.fill(.black) }
            .clipShape(outline)
    }

    /// Hugs the notch, with the shackle opening away from it; on a pill it stays at the outer edge and opens
    /// into the empty centre, and only the whole pill fades.
    @ViewBuilder
    private func icon(_ layout: IslandLayout) -> some View {
        let sideWidth = (layout.compactSize.width - layout.notchWidth) / 2
        if layout.hasNotch {
            LockScreenLockIcon(isLocked: viewModel.isLocked, opening: .leading)
                .islandEntranceStep(0)
                .animation(IslandAnimation.contentReveal(appearing: isOpen, reduceMotion: reduceMotion)) {
                    $0.opacity(isOpen ? 1 : 0)
                }
                .environment(\.islandEntranceAnchor, .trailing)
                .environment(\.isIslandContentVisible, isOpen)
                .padding(.trailing, IslandSpacing.notchInset)
                .frame(width: sideWidth, alignment: .trailing)
        } else {
            LockScreenLockIcon(isLocked: viewModel.isLocked, opening: .trailing)
                .padding(.leading, IslandSpacing.compactInset)
                .frame(width: sideWidth, alignment: .leading)
        }
    }
}

#if DEBUG
#Preview("Lock-only island") {
    LockScreenCompactIndicator(viewModel: LockScreenPreviewSupport.viewModel(state: .locked),
                               currentLayout: { IslandPreviewSupport.notchedLayout })
        .frame(width: 296, height: 38)
}

#Preview("Lock-only pill") {
    LockScreenCompactIndicator(viewModel: LockScreenPreviewSupport.viewModel(state: .locked),
                               currentLayout: { IslandPreviewSupport.floatingLayout })
        .frame(width: 296, height: 38)
}
#endif
