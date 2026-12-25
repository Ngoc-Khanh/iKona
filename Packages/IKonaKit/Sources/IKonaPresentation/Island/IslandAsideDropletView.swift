import IKonaDomain
import SwiftUI

/// The droplet beside the island holding the activity an alert pushed aside.
struct IslandAsideDropletView: View {
    /// Outlasts the droplet's fade.
    private static let badgeLinger = IslandAnimation.compactAdornmentFadeDuration + .milliseconds(100)

    /// Non-nil while the droplet is out.
    let activity: IslandActivity?
    let contentRegistry: IslandContentRegistry
    /// Keeps the last badge drawn while the droplet goes back in.
    @State private var held: IslandActivity?
    @State private var isOut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        IslandDropletView(edge: .trailing, isShown: activity != nil) { badge }
            // Its resting pose is only kept up while motion is on, so switching Reduce Motion starts it anew.
            .id(reduceMotion)
            .environment(\.isIslandContentVisible, activity != nil)
            .onChange(of: activity, initial: true) { _, activity in
                if let activity { held = activity }
            }
            .onPreferenceChange(IslandAdornmentPresenceKey.self) { isOut = $0 }
            // Once back in, drop the badge so its observation tasks end. With Reduce Motion the droplet is still
            // fading then, and a badge removed early would slip off it.
            .task(id: activity != nil || isOut) {
                guard activity == nil, !isOut else { return }
                try? await Task.sleep(for: Self.badgeLinger)
                guard !Task.isCancelled else { return }
                held = nil
            }
            // This droplet never holds back a leaving compact island.
            .transformPreference(IslandAdornmentPresenceKey.self) { $0 = false }
    }

    private var badge: some View {
        let shown = activity ?? held
        return ZStack {
            if let shown, let view = contentRegistry.provider(for: shown.kind).asideBadge(for: shown) {
                view.id(shown.kind).transition(.opacity)
            }
        }
        .animation(IslandAnimation.compactAdornmentFade, value: shown?.kind)
    }
}

#if DEBUG
#Preview("Aside droplet") {
    IslandAsideDropletView(
        activity: IslandPreviewSupport.demoActivity,
        contentRegistry: IslandContentRegistry(providers: [AsidePreviewProvider()])
    )
    .padding(60)
    .background(.gray)
}

private struct AsidePreviewProvider: IslandContentProvider {
    var kind: IslandActivityKind { IslandPreviewSupport.demoActivity.kind }
    func compactLeading(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func compactTrailing(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView { AnyView(EmptyView()) }
    func asideBadge(for activity: IslandActivity) -> AnyView? {
        AnyView(Image(systemName: "music.note").foregroundStyle(.white))
    }
}
#endif
