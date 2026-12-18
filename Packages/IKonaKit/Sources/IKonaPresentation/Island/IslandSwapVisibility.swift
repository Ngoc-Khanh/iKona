import SwiftUI

/// Samples the same spring or easing as the outline without fading the outline itself.
struct IslandSwapVisibility: ViewModifier, Animatable {
    var openness: Double
    let closing: Bool
    let reduceMotion: Bool

    var animatableData: Double {
        get { openness }
        set { openness = newValue }
    }

    nonisolated static func opacity(openness: Double, closing: Bool) -> Double {
        // Fade while the wing retracts; leave the narrowest part of the pinch to the outline alone.
        let threshold = closing ? 0.5 : 2.0 / 3
        let progress = min(1, max(0, (openness - threshold) / (1 - threshold)))
        return progress * progress * (3 - 2 * progress)
    }

    func body(content: Content) -> some View {
        let visibility = reduceMotion ? 1 : Self.opacity(openness: openness, closing: closing)
        content.blur(radius: 3 * (1 - visibility)).opacity(visibility)
    }
}
