import SwiftUI

/// A player control: a faint rounded square shows behind it while the pointer is over it, and it shrinks
/// and dims while pressed. The square is the button's hit area.
struct MusicControlButtonStyle: ButtonStyle {
    static let size = CGSize(width: 48, height: 46)
    private static let cornerRadius: CGFloat = 16
    private static let hoverOpacity = 0.1
    private static let pressedOpacity = 0.15

    func makeBody(configuration: Configuration) -> some View {
        HighlightedLabel(configuration: configuration)
    }

    private struct HighlightedLabel: View {
        let configuration: Configuration
        @State private var isHovering = false
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: MusicControlButtonStyle.cornerRadius, style: .continuous)
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.85 : 1)
                .opacity(configuration.isPressed ? 0.6 : 1)
                .animation(.spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
                .frame(width: MusicControlButtonStyle.size.width, height: MusicControlButtonStyle.size.height)
                .background(shape.fill(.white.opacity(highlightOpacity)))
                .contentShape(shape)
                .onContinuousHover { phase in
                    if case .active = phase { isHovering = true } else { isHovering = false }
                }
                .animation(hoverAnimation, value: isHovering)
        }

        private var highlightOpacity: Double {
            guard isEnabled, isHovering else { return 0 }
            return configuration.isPressed ? MusicControlButtonStyle.pressedOpacity : MusicControlButtonStyle.hoverOpacity
        }

        private var hoverAnimation: Animation {
            reduceMotion ? .easeInOut(duration: 0.15) : .spring(response: 0.4, dampingFraction: 1)
        }
    }
}
