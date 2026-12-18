import IKonaDomain

/// Finds the content provider for an activity kind, falling back to a default, and holds the home
/// content shown when no activity is displayed.
public struct IslandContentRegistry {
    private let providers: [IslandActivityKind: any IslandContentProvider]
    private let fallback = FallbackIslandContentProvider()
    /// Without one, the island has nothing to show when it expands with no activity.
    public let home: (any IslandHomeContentProvider)?

    /// When several providers share a kind, the last one wins.
    public init(providers: [any IslandContentProvider], home: (any IslandHomeContentProvider)? = nil) {
        self.providers = Dictionary(providers.map { ($0.kind, $0) }, uniquingKeysWith: { _, last in last })
        self.home = home
    }

    public func provider(for kind: IslandActivityKind) -> any IslandContentProvider {
        providers[kind] ?? fallback
    }

    /// Whether the expanded island shows the home content while `activity` is displayed: with no
    /// activity, or with one of the kind the home content stands for.
    public func showsHome(for activity: IslandActivity?) -> Bool {
        guard let home else { return false }
        guard let activity else { return true }
        return activity.kind == home.expandedActivityKind
    }

    /// The expanded size `activity` asks for in `layout`: the compact island grown by its provider's
    /// `expandedExtent(for:)`. `nil` keeps the standard size, as for home content and no activity.
    public func expandedSize(for activity: IslandActivity?, in layout: IslandLayout) -> IslandSize? {
        guard let activity, !showsHome(for: activity),
              let extent = provider(for: activity.kind).expandedExtent(for: activity)
        else { return nil }
        return IslandSize(
            width: layout.compactSize.width + extent.leading + extent.trailing,
            height: layout.compactSize.height + extent.bottom
        )
    }
}
