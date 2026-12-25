import SwiftUI

/// The size of the preview island last seen in the Settings window, which the next pane's island starts from.
@MainActor final class SettingsIslandMorph {
    var lastSize: CGSize?
}

extension EnvironmentValues {
    /// Joins the preview islands of all panes, so the outline changes shape when the pane changes. `nil`
    /// when nothing should move, as with Reduce Motion.
    @Entry var settingsIslandMorph: SettingsIslandMorph?
}

extension View {
    /// Marks the black outline of a preview island, drawn behind its content, as the one all panes share.
    func settingsIslandOutline() -> some View {
        modifier(SettingsIslandOutline())
    }

    /// Fades a preview island's content in once its outline is on its way to the new shape.
    func settingsIslandContent() -> some View {
        modifier(SettingsIslandContent())
    }
}

/// Draws the outline at the previous pane's size, then lets it settle to its own. Only one outline is ever
/// on screen, and the layout around it already has its final size.
private struct SettingsIslandOutline: ViewModifier {
    @Environment(\.settingsIslandMorph) private var morph
    @State private var startSize: CGSize?

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            let size = startSize ?? proxy.size
            content
                .frame(width: size.width, height: size.height)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                .onAppear {
                    guard let morph else { return }
                    startSize = morph.lastSize
                    morph.lastSize = proxy.size
                }
                .onChange(of: proxy.size) { _, size in morph?.lastSize = size }
        }
        .onChange(of: startSize) { _, size in
            guard size != nil else { return }
            withAnimation(.spring(duration: 0.45, bounce: 0.22)) { startSize = nil }
        }
    }
}

private struct SettingsIslandContent: ViewModifier {
    @Environment(\.settingsIslandMorph) private var morph
    @State private var hasAppeared = false

    func body(content: Content) -> some View {
        content
            .opacity(morph == nil || hasAppeared ? 1 : 0)
            .animation(.easeOut(duration: 0.2).delay(0.18), value: hasAppeared)
            .onAppear { hasAppeared = true }
    }
}
