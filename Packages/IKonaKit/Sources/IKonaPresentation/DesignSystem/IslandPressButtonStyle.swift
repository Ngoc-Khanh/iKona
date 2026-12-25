import SwiftUI

/// A button on the island: it shrinks and dims while pressed, and with `highlightRadius` a faint shape shows
/// behind it while the pointer is on it.
struct IslandPressButtonStyle: ButtonStyle {
    /// For a wide row, with a `.leading` anchor so its text stays in place.
    static let rowScale: CGFloat = 0.94

    var scale = IslandPressEffect.defaultScale
    var anchor = UnitPoint.center
    var highlightRadius: CGFloat?

    static let row = IslandPressButtonStyle(scale: rowScale, anchor: .leading)

    func makeBody(configuration: Configuration) -> some View {
        Label(configuration: configuration, style: self)
    }

    private struct Label: View {
        let configuration: Configuration
        let style: IslandPressButtonStyle
        @State private var isHovering = false

        var body: some View {
            configuration.label
                .modifier(IslandPressEffect(isPressed: configuration.isPressed, scale: style.scale, anchor: style.anchor))
                .background {
                    if let radius = style.highlightRadius {
                        IslandButtonHighlight(shape: .rect(cornerRadius: radius, style: .continuous),
                                              isHovering: isHovering, isPressed: configuration.isPressed)
                    }
                }
                .onIslandButtonHover { isHovering = $0 }
        }
    }
}

/// What a press does to a button's label. Reduce Motion keeps the dimming only.
struct IslandPressEffect: ViewModifier {
    static let defaultScale: CGFloat = 0.85
    static let opacity = 0.6

    let isPressed: Bool
    var scale = Self.defaultScale
    var anchor = UnitPoint.center
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && !reduceMotion ? scale : 1, anchor: anchor)
            .opacity(isPressed ? Self.opacity : 1)
            .animation(IslandAnimation.press(reduceMotion: reduceMotion), value: isPressed)
    }
}

/// The faint shape behind a button the pointer is on, or over one that has a fill.
struct IslandButtonHighlight<S: Shape>: View {
    let shape: S
    let isHovering: Bool
    let isPressed: Bool
    var hoverOpacity = 0.1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        shape.fill(.white.opacity(isHovering ? isPressed ? 0.15 : hoverOpacity : 0))
            .animation(IslandAnimation.buttonHighlight(reduceMotion: reduceMotion), value: isHovering)
    }
}

extension View {
    func onIslandButtonHover(_ action: @escaping (Bool) -> Void) -> some View {
        onContinuousHover { phase in
            if case .active = phase { action(true) } else { action(false) }
        }
    }
}

#if DEBUG
#Preview {
    HStack(spacing: 20) {
        Button {} label: { Image(systemName: "chevron.right").frame(width: 20, height: 24).contentShape(Rectangle()) }
            .buttonStyle(IslandPressButtonStyle(highlightRadius: 7))
        Button {} label: { Text(verbatim: "Weekly team sync").contentShape(Rectangle()) }
            .buttonStyle(IslandPressButtonStyle.row)
    }
    .foregroundStyle(.white)
    .padding()
    .background(.black)
}
#endif
