import SwiftUI

public extension View {
    /// Lets this piece of compact content arrive after the island opened, as one step of a short
    /// sequence: step 0 first, then 1, and so on, a few frames apart. The island owns the timing and the
    /// motion (a pop out of a blur, growing from the notch's edge beside the notch); the content only says
    /// its place in the order.
    /// The sequence plays once, the first time the content is on screen, so later value changes do not
    /// replay it. With Reduce Motion the content is there at once.
    func islandEntranceStep(_ order: Int) -> some View {
        modifier(IslandEntranceStep(order: order))
    }
}

private struct IslandEntranceStep: ViewModifier {
    let order: Int
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.islandEntranceAnchor) private var anchor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasArrived = false

    func body(content: Content) -> some View {
        let arrived = hasArrived || reduceMotion
        content
            .opacity(arrived ? 1 : 0)
            .blur(radius: arrived ? 0 : IslandAnimation.entranceStepBlurRadius)
            .scaleEffect(arrived ? 1 : IslandAnimation.entranceStepScale, anchor: anchor)
            .onAppear { arriveIfVisible(isVisible) }
            .onChange(of: isVisible) { _, visible in arriveIfVisible(visible) }
    }

    private func arriveIfVisible(_ visible: Bool) {
        guard visible, !hasArrived else { return }
        withAnimation(IslandAnimation.entranceStep(order, reduceMotion: reduceMotion)) { hasArrived = true }
    }
}

extension EnvironmentValues {
    /// Where an entrance step grows from: the notch's edge beside the notch, set by the island for each
    /// side of the compact content, else the step's centre.
    @Entry var islandEntranceAnchor = UnitPoint.center
}
