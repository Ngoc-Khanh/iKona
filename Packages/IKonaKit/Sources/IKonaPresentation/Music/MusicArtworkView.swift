import SwiftUI

/// The album artwork fitted inside a square box at its own shape (square up to 16:9, like a video
/// thumbnail), or a note on a grey tile without one. A new song flips the tile like a card; new
/// artwork for the same song (a sharper image arriving late) cross-fades on the tile.
struct MusicArtworkView: View {
    let image: CGImage?
    /// The artwork's identity; a change within the same song cross-fades the image.
    let artworkID: String?
    /// The song's identity; a change flips the tile.
    let songID: String?
    /// The square box's side; a wide image fills its width and is centred vertically.
    let size: CGFloat
    /// The radius of a square tile; a wide tile's radius shrinks with its height.
    let cornerRadius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            tile
                .id(songID)
                .transition(reduceMotion ? .opacity.animation(.easeInOut(duration: 0.2)) : Self.flip)
        }
        .frame(width: size, height: size / aspectRatio)
        .frame(width: size, height: size)
        .animation(.spring(duration: 0.3, bounce: 0), value: aspectRatio)
        .accessibilityElement()
        .accessibilityLabel(Text("Album artwork", bundle: .module))
    }

    private var aspectRatio: CGFloat {
        MusicArtworkDecoder.aspectRatio(of: image)
    }

    private var tileCornerRadius: CGFloat {
        cornerRadius / aspectRatio
    }

    private var tile: some View {
        RoundedRectangle(cornerRadius: tileCornerRadius, style: .continuous)
            .fill(.white.opacity(0.12))
            .overlay {
                ZStack {
                    if let image {
                        Image(decorative: image, scale: 1).resizable().aspectRatio(contentMode: .fill)
                    } else {
                        // Scaled rather than sized by font, so the note follows the tile as it moves.
                        Image(systemName: "music.note")
                            .resizable()
                            .scaledToFit()
                            .fontWeight(.medium)
                            .foregroundStyle(.white.opacity(0.6))
                            .frame(width: size * 0.42, height: size * 0.42)
                    }
                }
                .id(artworkID)
                .transition(.opacity.animation(.easeInOut(duration: 0.25)))
            }
            .clipShape(RoundedRectangle(cornerRadius: tileCornerRadius, style: .continuous))
    }
}

extension MusicArtworkView {
    /// A card flip faked in 2D: the old tile narrows to a sliver, blurring and brightening as it turns
    /// away, then the new one widens from that sliver and settles with a little spring. Built from
    /// SwiftUI's own effects through `Transition`: a custom `Animatable` modifier is evaluated every
    /// frame but reaches the island's panel only now and then, so the flip stuttered.
    private static let flip = AnyTransition(AsymmetricTransition(
        insertion: SqueezeTransition(blurRadius: 4.5).animation(.spring(duration: 0.275, bounce: 0.375).delay(0.15)),
        removal: SqueezeTransition(blurRadius: 2.5).animation(.easeIn(duration: 0.15))
    ))
}

/// Narrows the tile about its centre to a sliver outside the identity phase, blurring and brightening it.
/// The sliver of a leaving tile disappears with it, and an arriving one starts as the same sliver.
private struct SqueezeTransition: Transition {
    private static let narrowestScale: CGFloat = 0.0825
    private static let brightness: Double = 0.225

    let blurRadius: CGFloat

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .scaleEffect(x: phase.isIdentity ? 1 : Self.narrowestScale, y: 1)
            .blur(radius: phase.isIdentity ? 0 : blurRadius)
            .brightness(phase.isIdentity ? 0 : Self.brightness)
    }
}

#if DEBUG
#Preview("Artwork — placeholder") {
    MusicArtworkView(image: nil, artworkID: nil, songID: "a", size: 56, cornerRadius: 12)
        .padding()
        .background(.black)
}
#endif
