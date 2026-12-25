import CoreGraphics
import IKonaDomain
import SwiftUI

/// Finds the content provider for an activity kind, falling back to a default, and holds the home
/// content shown when no activity is displayed.
public struct IslandContentRegistry {
    private let providers: [IslandActivityKind: any IslandContentProvider]
    private let fallback = FallbackIslandContentProvider()
    /// Without one, the island has nothing to show when it expands with no activity.
    public let home: (any IslandHomeContentProvider)?
    private let pullPageProvider: (any IslandPullPageProvider)?

    /// When several providers share a kind, the last one wins.
    public init(providers: [any IslandContentProvider], home: (any IslandHomeContentProvider)? = nil,
                pullPage: (any IslandPullPageProvider)? = nil) {
        self.providers = Dictionary(providers.map { ($0.kind, $0) }, uniquingKeysWith: { _, last in last })
        self.home = home
        pullPageProvider = pullPage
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

    /// Whether the expanded content of `activity` is the page a pull offers.
    func isPullPageActivity(_ activity: IslandActivity?) -> Bool {
        activity != nil && activity?.kind == pullPageProvider?.pullPageActivityKind
    }

    func hasPullPage(for activity: IslandActivity?) -> Bool {
        guard let pullPageProvider, pullPageProvider.isPullPageAvailable else { return false }
        return !isPullPageActivity(activity) || home != nil
    }

    /// The home content here draws its own shared elements: the host's belong to the content underneath.
    func pullPage(isHome: Bool) -> AnyView? {
        isHome ? home.map { AnyView($0.home().environment(\.islandHostsSharedElements, false)) } : pullPageProvider?.pullPage()
    }

    func adornmentReserve(for activity: IslandActivity, in layout: IslandLayout) -> CGFloat? {
        let provider = provider(for: activity.kind)
        let entry = provider.compactEntryExtent(for: activity)?.clamped ?? .zero
        return provider.compactAdornmentOutset(for: activity).fittingAdornmentReserveHalfWidth(in: layout, entry: entry)
    }

    /// Resolves the provider's request using the base layout. `nil` keeps the standard size, as for home content.
    public func expandedSize(for activity: IslandActivity?, in layout: IslandLayout) -> IslandSize? {
        guard let activity, !showsHome(for: activity) else { return nil }
        let provider = provider(for: activity.kind)
        if let preferred = provider.preferredExpandedSize(for: activity) {
            return layout.resolvedExpandedSize(fitting: preferred, permitsGrowth: true)
        }
        guard let extent = provider.expandedExtent(for: activity) else { return nil }
        let preferred = IslandSize(
            width: layout.compactSize.width + extent.leading + extent.trailing,
            height: layout.compactSize.height + extent.bottom
        )
        return layout.resolvedExpandedSize(fitting: preferred, permitsGrowth: false)
    }

    /// The kind whose shared elements are drawn: the home content's while it stands in for `activity`,
    /// so they stay put when that activity leaves an open island.
    func sharedElementKind(for activity: IslandActivity?) -> IslandActivityKind? {
        showsHome(for: activity) ? home?.expandedActivityKind : activity?.kind
    }
}
