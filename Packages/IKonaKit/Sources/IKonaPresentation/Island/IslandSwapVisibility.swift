import SwiftUI

/// Samples the same spring or easing as the outline without fading the outline itself.
struct IslandSwapVisibility: ViewModifier, Animatable {
    var openness: Double
    let closing: IslandWidgetSwap.Handoff?
    let arrival: IslandWidgetSwap.Handoff?
    let reduceMotion: Bool

    var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    nonisolated static func opacity(
        openness: Double, closing: IslandWidgetSwap.Handoff?, arrival: IslandWidgetSwap.Handoff? = nil
    ) -> Double {
        let range = switch (closing, arrival) {
        // The expanded layer fades itself on the way in; this only makes sure it ends at nothing.
        case (.collapse, _): 0.0...0.3
        // Without a pinch the outline is never too narrow for its content.
        case (.direct, _), (nil, .direct), (nil, .collapse): 0.0...1
        // Gone about 0.15 s in, while the outline is still on its way; the next content mounts from nothing then.
        case (.glide, _), (nil, .glide): 0.4...1
        // Fade while the wing retracts; leave the narrowest part of the pinch to the outline alone.
        case (.pinch, _): 0.5...1
        case (nil, _): (2.0 / 3)...1
        }
        let progress = min(1, max(0, (openness - range.lowerBound) / (range.upperBound - range.lowerBound)))
        return progress * progress * (3 - 2 * progress)
    }

    func body(content: Content) -> some View {
        let visibility = reduceMotion ? 1 : Self.opacity(openness: openness, closing: closing, arrival: arrival)
        content.blur(radius: 3 * (1 - visibility)).opacity(visibility)
    }
}
