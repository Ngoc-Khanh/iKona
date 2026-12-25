import IKonaDomain
import SwiftUI

/// Changes the drawn mode and expanded size in the transaction that owns the panel reservation.
@MainActor @Observable
final class IslandExpandedTransition {
    struct Target: Equatable {
        let mode: IslandMode
        let size: IslandSize?
        var layout: IslandLayout? = nil
    }

    private(set) var shown = Target(mode: .hidden, size: nil)
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var isAnimating = false
    @ObservationIgnored private var release: (@MainActor () -> Void)?

    func update(_ target: Target, setExpandedSize: (IslandSize?, UInt64) -> (@MainActor () -> Void)?) {
        guard shown != target else { return }
        if let layout = target.layout, shown.size != target.size || shown.layout != target.layout,
           let completion = setExpandedSize(target.size, layout.revision) {
            release = completion
        }
        if shown.layout != target.layout {
            // The panel is already bounded to the new display; discard the previous screen's spring.
            generation += 1
            let ticket = generation
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { shown = target }
            settle(ticket)
            return
        }
        let animates = shown.mode != target.mode || (target.mode == .expanded && shown.size != target.size)
        guard animates else {
            shown = target
            if !isAnimating { settle(generation) }
            return
        }
        generation += 1
        let ticket = generation
        isAnimating = true
        // Scoped host animations still select their own spring or reveal timing. Wait until their
        // animations are removed, not merely logically complete while the spring is still settling.
        var transaction = Transaction()
        transaction.addAnimationCompletion(criteria: .removed) { self.settle(ticket) }
        withTransaction(transaction) { shown = target }
    }

    private func settle(_ ticket: Int) {
        guard ticket == generation else { return }
        isAnimating = false
        let completion = release
        release = nil
        completion?()
    }
}

struct IslandExpandedLayer: View {
    let content: AnyView
    let layout: IslandLayout
    let mode: IslandMode
    let surroundsNotch: Bool
    /// Another activity, or none, is about to take this card's place once the outline has collapsed. Known
    /// before the mode changes, so the first drawn frame already picks the slower fade.
    var isHeld = false
    /// How a pull draws this layer, and whether the other of its two layers covers this one.
    var pullLayer = IslandPullLayer.shown
    var isCovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let blur = reduceMotion ? 0 : IslandAnimation.contentBlurRadius
        let compactScale = reduceMotion ? 1 : IslandAnimation.collapsedContentScale
        let isActive = mode == .expanded && !isCovered
        return content
            .padding(.top, layout.hasNotch && !surroundsNotch ? layout.compactSize.height : 0)
            .frame(width: layout.expandedSize.width, height: layout.expandedSize.height, alignment: .top)
            .coordinateSpace(.named(IslandSharedElementSlotFrame.layerSpace))
            .islandPullLayer(pullLayer)
            .scaleEffect(mode == .expanded ? 1 : compactScale, anchor: .top)
            .animation(IslandAnimation.expandedContent(isExpanded: mode == .expanded, isHeld: isHeld, reduceMotion: reduceMotion)) {
                $0.blur(radius: mode == .expanded ? 0 : blur)
                    .opacity(mode == .expanded ? 1 : 0)
                    .offset(y: mode == .expanded || reduceMotion ? 0 : IslandAnimation.collapsedContentOffset)
            }
            .allowsHitTesting(isActive)
            .accessibilityHidden(!isActive)
            .environment(\.isIslandContentVisible, isActive)
    }
}
