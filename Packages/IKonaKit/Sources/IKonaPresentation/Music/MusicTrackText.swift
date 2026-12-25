import SwiftUI

/// The track's title above its artist, both scrolling in step when they do not fit, or "Not Playing".
/// With `onTitleTap` the title is a button that shrinks a little and dims while pressed, like the
/// controls; the artist is not.
public struct MusicTrackText: View {
    private static let inset: CGFloat = 4.5
    private static let spacing: CGFloat = 1.5
    private static let titleHeight: CGFloat = 16
    private static let artistHeight: CGFloat = 15.5
    private static let titleFont = Font.system(size: 13.5, weight: .semibold)
    private static let artistFont = Font.system(size: 12, weight: .medium)

    private let title: String?
    private let artist: String?
    private let artistOpacity: Double
    private let onTitleTap: (() -> Void)?
    @State private var timing = MusicMarqueeTiming(startDate: .now, longestDistance: 0)
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(title: String?, artist: String?, artistOpacity: Double = 0.7, onTitleTap: (() -> Void)? = nil) {
        self.title = title
        self.artist = artist
        self.artistOpacity = artistOpacity
        self.onTitleTap = onTitleTap
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            lines
                .id(TrackKey(title: title, artist: artist))
                .transition(Self.change(reduceMotion: reduceMotion))
        }
        .lineLimit(1)
        .onPreferenceChange(MusicMarqueeDistanceKey.self) { distance in
            timing.longestDistance = distance
        }
        .onChange(of: title) { restart() }
        .onChange(of: artist) { restart() }
        .onChange(of: isVisible) { restart() }
        .accessibilityElement(children: .combine)
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            Group {
                if let title {
                    titleLine(title)
                } else {
                    Text("Not Playing", bundle: .module).font(Self.titleFont)
                        .padding(.leading, Self.inset)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(height: Self.titleHeight)
            if let artist {
                MusicMarqueeText(
                    text: artist,
                    font: Self.artistFont,
                    leadingInset: Self.inset,
                    color: .white.opacity(artistOpacity),
                    timing: timing
                )
                    .frame(height: Self.artistHeight)
            }
        }
    }

    @ViewBuilder
    private func titleLine(_ title: String) -> some View {
        let text = MusicMarqueeText(text: title, font: Self.titleFont, leadingInset: Self.inset, timing: timing)
        if let onTitleTap {
            Button(action: onTitleTap) { text.contentShape(Rectangle()) }
                .buttonStyle(TitleButtonStyle())
        } else {
            text
        }
    }

    /// The old lines blur and fade away quickly; the new ones come out of a blur a moment later, so the
    /// two never read on top of each other. Reduce Motion gets a plain cross-fade.
    private static func change(reduceMotion: Bool) -> AnyTransition {
        if reduceMotion { return .opacity.animation(.easeInOut(duration: 0.2)) }
        return .asymmetric(
            insertion: .modifier(active: BlurFade(isActive: true), identity: BlurFade(isActive: false))
                .animation(.easeOut(duration: 0.3).delay(0.1)),
            removal: .modifier(active: BlurFade(isActive: true), identity: BlurFade(isActive: false))
                .animation(.easeIn(duration: 0.15))
        )
    }

    private func restart() {
        timing.startDate = .now
    }
}

/// The controls' press effect, scaled less and from the leading edge so the title stays in place.
private struct TitleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1, anchor: .leading)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(IslandAnimation.press(reduceMotion: false), value: configuration.isPressed)
    }
}

/// What the lines show; a new value replaces them with the blur transition.
private struct TrackKey: Hashable {
    let title: String?
    let artist: String?
}

/// Hides the lines behind a blur and a fade while active.
private struct BlurFade: ViewModifier {
    let isActive: Bool

    func body(content: Content) -> some View {
        content
            .blur(radius: isActive ? 8 : 0)
            .opacity(isActive ? 0 : 1)
    }
}

#if DEBUG
#Preview("Track text") {
    VStack(alignment: .leading, spacing: 16) {
        MusicTrackText(title: "Viên Đá Nhỏ (prod.Zenzy x htingale) — extended mix", artist: "Zenzy, htingale")
        MusicTrackText(title: "Short", artist: "A much longer artist name than fits")
        MusicTrackText(title: nil, artist: nil)
    }
    .foregroundStyle(.white)
    .frame(width: 200)
    .padding()
    .background(.black)
}
#endif
