import SwiftUI

/// One line of text that scrolls sideways when it does not fit, like a track title: it rests, glides
/// left until its copy takes its place, and starts over. Edges fade so the text slides in and out. It
/// scrolls only while its layer is on screen and Reduce Motion is off; otherwise it truncates.
///
/// While it scrolls, the text and its copy are drawn once into an image that `ScrollingStrip` glides, so
/// the motion costs iKona nothing per frame.
///
/// Given a shared `timing`, it moves in step with the other marquees of its group; it reports its own
/// glide through `MusicMarqueeDistanceKey` so the group's owner can find the longest, and through
/// `MusicMarqueeRevealKey` how far it glides before its end is in view.
///
/// A centred marquee that fits springs from its leading edge to the centre as it appears, and springs
/// to the new centre whenever its text or width changes.
struct MusicMarqueeText: View {
    private static let gap: CGFloat = 24
    /// The share of the width that fades at each edge.
    private static let fadeFraction: CGFloat = 0.03
    /// Critically damped, so the text settles at the centre without overshooting it.
    private static let alignment = Animation.interpolatingSpring(mass: 1, stiffness: 360, damping: 38)

    let text: String
    let font: Font
    /// Space before the text inside the faded edge, so the first letter never sits in the fade.
    var leadingInset: CGFloat = 0
    var kerning: CGFloat = 0
    /// The text's colour. Set here rather than inherited, because the scrolling image is drawn apart from
    /// the view's environment.
    var color: Color = .white
    /// Centres the text when it fits instead of starting it at `leadingInset`.
    var isCentered = false
    /// A symbol in front of the text that scrolls with it.
    var leadingSymbol: MusicMarqueeSymbol?
    var timing: MusicMarqueeTiming?
    @State private var textSize = CGSize.zero
    @State private var isAligned = false
    @State private var startDate = Date.now
    @State private var strip: Strip?
    @Environment(\.displayScale) private var displayScale
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let overflows = textSize.width + leadingInset > geometry.size.width + 0.5
            let scrolls = overflows && isVisible && !reduceMotion
            line(width: geometry.size.width, scrolls: scrolls)
                .preference(key: MusicMarqueeDistanceKey.self, value: scrolls ? distance : 0)
                .preference(key: MusicMarqueeRevealKey.self, value: scrolls ? reveal(width: geometry.size.width) : 0)
        }
        .frame(height: textSize.height)
        .background(alignment: .leading) {
            label.fixedSize().hidden()
                .onGeometryChange(for: CGSize.self, of: \.size) { textSize = $0 }
        }
        .onChange(of: text) { startDate = .now }
        .onChange(of: isVisible) { startDate = .now }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: text))
    }

    @ViewBuilder
    private func line(width: CGFloat, scrolls: Bool) -> some View {
        if scrolls {
            Group {
                if let strip, strip.key == stripKey, let glide = currentTiming.glide(distance: distance) {
                    ScrollingStrip(
                        image: strip.image,
                        scale: displayScale,
                        leadingInset: leadingInset,
                        fadeFraction: Self.fadeFraction,
                        glide: glide
                    )
                } else {
                    // The strip's first frame, until its image is drawn.
                    label.fixedSize().padding(.leading, leadingInset).mask(fadeMask(width: width))
                }
            }
            .frame(width: width, height: textSize.height, alignment: .leading)
            .clipped()
            .task(id: stripKey) { drawStrip() }
        } else if isCentered {
            label.fixedSize()
                .offset(x: restingOffset(width: width))
                .frame(width: width, alignment: .leading)
                .animation(reduceMotion ? nil : Self.alignment, value: restingOffset(width: width))
                .onAppear { isAligned = true }
        } else {
            label
                .padding(.leading, leadingInset)
                .frame(width: width, alignment: .leading)
                .truncationMode(.tail)
        }
    }

    private var label: some View {
        HStack(spacing: leadingSymbol?.padding ?? 0) {
            if let leadingSymbol {
                Image(systemName: leadingSymbol.name)
                    .font(.system(size: leadingSymbol.size, weight: .semibold))
                    .foregroundStyle(leadingSymbol.color)
            }
            Text(verbatim: text).font(font).kerning(kerning).lineLimit(1)
        }
        .foregroundStyle(color)
    }

    /// Where a centred text that fits rests: the leading inset until it has appeared, then the centre.
    private func restingOffset(width: CGFloat) -> CGFloat {
        guard isAligned || reduceMotion, textSize.width > 0 else { return leadingInset }
        return max(leadingInset, ((width - textSize.width) / 2).rounded())
    }

    /// One text width plus the gap: after it, the copy sits exactly where the text began.
    private var distance: CGFloat {
        textSize.width + Self.gap
    }

    /// How far the text glides before its end leaves the trailing faded edge.
    private func reveal(width: CGFloat) -> CGFloat {
        max(0, leadingInset + textSize.width - width * (1 - Self.fadeFraction))
    }

    private var currentTiming: MusicMarqueeTiming {
        timing ?? MusicMarqueeTiming(startDate: startDate, longestDistance: distance)
    }

    private var stripKey: StripKey {
        StripKey(text: text, font: font, kerning: kerning, color: color, leadingSymbol: leadingSymbol, scale: displayScale)
    }

    /// The text and its copy, a gap apart: after one glide the copy sits exactly where the text began.
    private func drawStrip() {
        let renderer = ImageRenderer(content: HStack(spacing: Self.gap) {
            label.fixedSize()
            label.fixedSize()
        })
        renderer.scale = displayScale
        strip = renderer.cgImage.map { Strip(key: stripKey, image: $0) }
    }

    private func fadeMask(width: CGFloat) -> some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                .frame(width: width * Self.fadeFraction)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: width * Self.fadeFraction)
        }
    }
}

/// Everything the scrolling image is drawn from; a change draws it again.
private struct StripKey: Equatable {
    let text: String
    let font: Font
    let kerning: CGFloat
    let color: Color
    let leadingSymbol: MusicMarqueeSymbol?
    let scale: CGFloat
}

private struct Strip {
    let key: StripKey
    let image: CGImage
}

/// A symbol drawn in front of a marquee's text, in its own size and colour.
struct MusicMarqueeSymbol: Equatable {
    let name: String
    let size: CGFloat
    let color: Color
    /// The space between the symbol and the text.
    let padding: CGFloat
}

#if DEBUG
#Preview("Marquee") {
    VStack(alignment: .leading) {
        MusicMarqueeText(text: "Viên Đá Nhỏ (prod.Zenzy x htingale) — extended mix", font: .headline)
        MusicMarqueeText(text: "Short", font: .headline)
        MusicMarqueeText(
            text: "Centred",
            font: .headline,
            isCentered: true,
            leadingSymbol: MusicMarqueeSymbol(name: "music.note", size: 13, color: .gray, padding: 7)
        )
    }
    .foregroundStyle(.white)
    .frame(width: 200)
    .padding()
    .background(.black)
}
#endif
