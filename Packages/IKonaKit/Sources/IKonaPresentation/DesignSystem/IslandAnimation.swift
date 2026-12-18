import CoreGraphics
import IKonaDomain
import SwiftUI

/// Animations shared by the island: the outline springs with an overshoot when it opens and settles
/// without one when it closes, and content follows it with blur, fade and a short drop.
public enum IslandAnimation {
    /// Blur applied to content while it is scaled away during a mode change.
    public static let contentBlurRadius: CGFloat = 10
    /// Scale of the expanded content while the island is not expanded; it grows from here.
    public static let collapsedContentScale: CGFloat = 0.4
    /// Vertical offset of the expanded content while hidden; it drops into place as it appears.
    public static let collapsedContentOffset: CGFloat = -10
    /// How much the island scales, from its top edge, while the pointer is over it.
    public static let hoverScale = CGSize(width: 1.09, height: 1.15)

    /// The outline's animation into `mode`: a spring that overshoots when expanding, a slightly shorter
    /// one without overshoot when collapsing or hiding. Reduce Motion gets a short ease instead.
    public static func modeChange(to mode: IslandMode, reduceMotion: Bool) -> Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return mode == .expanded ? .spring(duration: 0.45, bounce: 0.4) : .spring(duration: 0.4, bounce: 0)
    }

    /// Closes the compact island onto the notch before another card takes its place: fast at first, then
    /// easing in without overshoot. The next card opens as soon as this is logically complete, without
    /// waiting for the spring's tail or resting on the notch, so the swap reads as one quick gesture.
    static let compactHandoffClose = Animation.spring(duration: 0.3, bounce: 0)
    /// Reopens the compact island to the new card's width and height in one spring.
    static let compactHandoffOpen = Animation.spring(duration: 0.6, bounce: 0.12)

    /// The compact island making room its content asked for (`IslandCompactExtent`). Room below opens
    /// with a quick spring and a slight bounce and settles back without overshoot; a stretch to one side
    /// eases out both ways, a little slower. Reduce Motion gets a short ease instead.
    public static func compactExtentChange(
        from previous: IslandCompactExtent,
        to extent: IslandCompactExtent,
        reduceMotion: Bool
    ) -> Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        guard extent.bottom != previous.bottom else { return .spring(duration: 0.45, bounce: 0) }
        return extent.grows(from: previous) ? .spring(duration: 0.3, bounce: 0.2) : .spring(duration: 0.35, bounce: 0)
    }

    /// The blur, fade and offset of one content layer: an appearing layer waits a moment so the outline
    /// leads, a leaving one fades at once so it never overflows the shrinking outline.
    public static func contentReveal(appearing: Bool, reduceMotion: Bool) -> Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return appearing ? .spring(duration: 0.3, bounce: 0).delay(0.06) : .easeOut(duration: 0.15)
    }

    /// Blur of a compact content step before it arrives (`islandEntranceStep(_:)`).
    static let entranceStepBlurRadius: CGFloat = 4
    /// Scale of a compact content step before it arrives. Beside the notch it grows out from the notch's
    /// edge (`islandEntranceAnchor`), so it seems to come out from behind the notch.
    static let entranceStepScale: CGFloat = 0.4
    /// When the first compact content step starts, counted from the island starting to open: the
    /// outline is then mostly open and the content layer visible, so the steps are seen one by one.
    static let entranceStepStart = 0.1
    /// Time between two compact content steps.
    static let entranceStepInterval = 0.05

    /// One step of compact content arriving as the island finishes opening: the steps follow each other
    /// a few frames apart, each popping out with a short, slightly bouncy spring. Reduce Motion gets no
    /// motion; the step is there at once.
    public static func entranceStep(_ order: Int, reduceMotion: Bool) -> Animation? {
        if reduceMotion { return nil }
        let delay = entranceStepStart + entranceStepInterval * Double(max(0, order))
        return .spring(duration: 0.4, bounce: 0.25).delay(delay)
    }

    /// A meter (a ring or a bar) filling up to its reading the first time it is on screen, once its
    /// entrance step has landed. Reduce Motion shows the reading at once.
    public static func meterFill(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(duration: 0.9, bounce: 0).delay(0.25)
    }

    /// One island content replacing another: the new one rises into place out of a blur a moment later,
    /// the old one drifts up and fades. Reduce Motion gets a plain cross-fade.
    public static func contentSwap(reduceMotion: Bool) -> AnyTransition {
        if reduceMotion { return .opacity.animation(.easeInOut(duration: 0.2)) }
        return .asymmetric(
            insertion: .modifier(
                active: ContentSwapEffect(isActive: true, blurRadius: 8, offset: 12),
                identity: ContentSwapEffect(isActive: false, blurRadius: 8, offset: 12)
            )
            .animation(.easeOut(duration: 0.3).delay(0.06)),
            removal: .modifier(
                active: ContentSwapEffect(isActive: true, blurRadius: 5.6, offset: -12),
                identity: ContentSwapEffect(isActive: false, blurRadius: 5.6, offset: -12)
            )
            .animation(.easeIn(duration: 0.225))
        )
    }

    /// Music's Classic ear springs out with a slight bounce and eases back in without one.
    static func classicMediaKey(showing: Bool, reduceMotion: Bool) -> Animation {
        if reduceMotion { return compactAdornmentFade }
        return showing ? .spring(duration: 0.45, bounce: 0.3) : .spring(duration: 0.45, bounce: 0)
    }

    /// Shows compact feedback without moving it when Reduce Motion is enabled.
    static let compactAdornmentFade: Animation = .easeInOut(duration: 0.2)

    /// The island swelling under the pointer, without a wobble.
    public static func hover(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0)
    }
}

/// Hides content behind a fade, a blur and a vertical shift while active.
private struct ContentSwapEffect: ViewModifier {
    let isActive: Bool
    let blurRadius: CGFloat
    let offset: CGFloat

    func body(content: Content) -> some View {
        content
            .opacity(isActive ? 0 : 1)
            .blur(radius: isActive ? blurRadius : 0)
            .offset(y: isActive ? offset : 0)
    }
}
