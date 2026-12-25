import IKonaDomain
import SwiftUI

/// How one of the two layers a pull switches between is drawn.
struct IslandPullLayer: Equatable {
    let opacity: Double
    let blurRadius: CGFloat
    let offset: CGFloat

    static let shown = IslandPullLayer(opacity: 1, blurRadius: 0, offset: 0)

    /// Where the next content waits: it comes in the way the content is pulled.
    static func waiting(for direction: IslandPullDirection, reduceMotion: Bool) -> IslandPullLayer {
        hidden(IslandDrift.page.entering, sign: direction == .down ? -1 : 1, reduceMotion: reduceMotion)
    }

    /// Where the old content goes: on in the same direction.
    static func gone(towards direction: IslandPullDirection, reduceMotion: Bool) -> IslandPullLayer {
        hidden(IslandDrift.page.leaving, sign: direction == .down ? 1 : -1, reduceMotion: reduceMotion)
    }

    private static func hidden(_ side: IslandDrift.Side, sign: CGFloat, reduceMotion: Bool) -> IslandPullLayer {
        IslandPullLayer(opacity: 0, blurRadius: reduceMotion ? 0 : side.blurRadius,
                        offset: reduceMotion ? 0 : sign * side.distance)
    }
}

/// Hands the stretch to the surface alone: a pull changes it many times a second, and nothing else has
/// to be drawn again.
struct IslandPullStretchReader<Content: View>: View {
    let pull: IslandPullViewModel?
    let content: Content

    var body: some View {
        IslandPullStretched(stretch: pull?.stretch ?? 0, content: content)
    }
}

private struct IslandPullStretched<Content: View>: View, Animatable {
    var stretch: CGFloat
    let content: Content

    var animatableData: CGFloat {
        get { stretch }
        set { stretch = newValue }
    }

    var body: some View { content.environment(\.islandPullStretch, stretch) }
}

extension View {
    func islandPullLayer(_ layer: IslandPullLayer) -> some View {
        blur(radius: layer.blurRadius).opacity(layer.opacity).offset(y: layer.offset)
    }
}
