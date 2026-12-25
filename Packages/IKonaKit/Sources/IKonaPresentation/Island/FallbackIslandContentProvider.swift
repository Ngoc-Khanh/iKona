import IKonaDomain
import SwiftUI

/// Content for activities whose kind has no provider: a dot, and the kind's name when expanded.
public struct FallbackIslandContentProvider: IslandContentProvider {
    public static let fallbackKind: IslandActivityKind = "fallback"

    public init() {}

    public var kind: IslandActivityKind { Self.fallbackKind }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(Circle().fill(.white).frame(width: 6, height: 6))
    }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(EmptyView())
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(
            Text(activity.kind.rawValue)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        )
    }
}
