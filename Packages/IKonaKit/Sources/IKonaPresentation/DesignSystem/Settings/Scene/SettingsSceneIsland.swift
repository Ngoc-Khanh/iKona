import SwiftUI

/// The island in a picture: a black body hanging from the top edge.
public struct SettingsSceneIsland<Content: View>: View {
    private let width: CGFloat
    private let height: CGFloat
    private let content: Content

    public init(width: CGFloat, height: CGFloat, @ViewBuilder content: () -> Content) {
        self.width = width
        self.height = height
        self.content = content()
    }

    public var body: some View {
        let radius = min(12, height * 0.4)
        content
            .font(.system(size: 8, weight: .bold))
            .lineLimit(1)
            .foregroundStyle(.white)
            .frame(width: width, height: height)
            .background(.black, in: UnevenRoundedRectangle(
                bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous
            ))
    }
}

extension SettingsSceneIsland where Content == EmptyView {
    public init(width: CGFloat, height: CGFloat) {
        self.init(width: width, height: height) { EmptyView() }
    }
}

/// The compact island in a picture, with something on each side.
public struct SettingsSceneCompactIsland<Leading: View, Trailing: View>: View {
    private let width: CGFloat
    private let leading: Leading
    private let trailing: Trailing

    public init(width: CGFloat = 78, @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.width = width
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        SettingsSceneIsland(width: width, height: 20) {
            HStack(spacing: 4) {
                leading
                Spacer(minLength: 0)
                trailing
            }
            .padding(.horizontal, 7)
        }
    }
}

#Preview {
    SettingsScene {
        SettingsSceneCompactIsland { SettingsSceneCover() } trailing: { Text(verbatim: "12′") }
    }
    .padding()
}
