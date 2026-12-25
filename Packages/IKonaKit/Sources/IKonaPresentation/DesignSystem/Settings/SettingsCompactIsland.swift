import SwiftUI

/// A miniature compact island for a Settings preview: content on both sides of the notch, and an
/// optional line below it, like a peek.
public struct SettingsCompactIsland<Leading: View, Trailing: View, Below: View>: View {
    private let leading: Leading
    private let trailing: Trailing
    private let below: Below
    private let hasBelow: Bool

    public init(
        @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing, @ViewBuilder below: () -> Below
    ) {
        self.leading = leading()
        self.trailing = trailing()
        self.below = below()
        hasBelow = Below.self != EmptyView.self
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: SettingsIslandMetrics.notchClearance) {
                leading.frame(minWidth: 18, alignment: .leading)
                Color.clear.frame(width: SettingsIslandMetrics.notchWidth)
                trailing.frame(minWidth: 18, alignment: .trailing)
            }
            .padding(.horizontal, SettingsIslandMetrics.outerInset)
            .frame(height: SettingsIslandMetrics.notchHeight)
            if hasBelow {
                below
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
        .foregroundStyle(.white)
        .fixedSize()
        .settingsIslandContent()
        .background {
            IslandShape(topCornerRadius: 6, bottomCornerRadius: hasBelow ? 18 : 10)
                .fill(.black)
                .settingsIslandOutline()
        }
    }
}

extension SettingsCompactIsland where Below == EmptyView {
    public init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.init(leading: leading, trailing: trailing, below: { EmptyView() })
    }
}

#Preview {
    VStack(spacing: 16) {
        SettingsCompactIsland { Image(systemName: "speaker.wave.2.fill") } trailing: { Text(verbatim: "64") }
        SettingsCompactIsland {
            RoundedRectangle(cornerRadius: 4).fill(.pink).frame(width: 18, height: 18)
        } trailing: {
            Image(systemName: "waveform")
        } below: {
            Text(verbatim: "Song ∙ Artist")
        }
    }
    .padding()
    .background(.gray)
}
