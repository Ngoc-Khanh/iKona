import IKonaDomain
@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("IslandContentRegistry")
struct IslandContentRegistryTests {
    @Test("a registered provider is found by its kind")
    func findsProvider() {
        let registry = IslandContentRegistry(providers: [DemoIslandContentProvider()])

        #expect(registry.provider(for: .demo).kind == .demo)
    }

    @Test("an unknown kind falls back to the default content")
    func fallsBack() {
        let registry = IslandContentRegistry(providers: [DemoIslandContentProvider()])

        #expect(registry.provider(for: "music").kind == FallbackIslandContentProvider.fallbackKind)
    }

    @Test("the last provider registered for a kind wins")
    func lastProviderWins() {
        let registry = IslandContentRegistry(providers: [
            NamedProvider(kind: "music", name: "first"),
            NamedProvider(kind: "music", name: "second"),
        ])

        #expect((registry.provider(for: "music") as? NamedProvider)?.name == "second")
    }

    @Test("the home content is the one registered, and absent by default")
    func homeContent() {
        let home = NamedHomeProvider(name: "music")

        #expect((IslandContentRegistry(providers: [], home: home).home as? NamedHomeProvider)?.name == "music")
        #expect(IslandContentRegistry(providers: []).home == nil)
    }

    @Test("the home content stays on screen for no activity and for an activity of the kind it stands for")
    func showsHome() {
        let registry = IslandContentRegistry(providers: [], home: NamedHomeProvider(name: "music", kind: "music"))

        #expect(registry.showsHome(for: nil))
        #expect(registry.showsHome(for: activity(kind: "music")))
        #expect(!registry.showsHome(for: activity(kind: "another")))
        #expect(!IslandContentRegistry(providers: []).showsHome(for: nil))
        let standalone = IslandContentRegistry(providers: [], home: NamedHomeProvider(name: "home", kind: nil))
        #expect(!standalone.showsHome(for: activity(kind: "music")))
    }

    @Test("shared elements stay with the home content's kind when its activity leaves")
    func sharedElementKind() {
        let registry = IslandContentRegistry(providers: [], home: NamedHomeProvider(name: "music", kind: "music"))

        #expect(registry.sharedElementKind(for: activity(kind: "music")) == "music")
        #expect(registry.sharedElementKind(for: nil) == "music")
        #expect(registry.sharedElementKind(for: activity(kind: "battery")) == "battery")
    }

    private func activity(kind: IslandActivityKind) -> IslandActivity {
        IslandActivity(id: "\(kind)", kind: kind, priority: .normal, startedAt: .distantPast)
    }

    @Test("expanded content sits below the notch unless its provider lays it out around the notch")
    func surroundsNotchDefault() {
        #expect(!NamedProvider(kind: "music", name: "first").expandedContentSurroundsNotch)
    }

    @Test("a pull offers its page over other content, and the home content over the page itself")
    func pullPage() {
        let home = NamedHomeProvider(name: "music", kind: "music")
        let registry = IslandContentRegistry(providers: [], home: home, pullPage: StubPullPage())
        #expect(registry.hasPullPage(for: nil) && registry.hasPullPage(for: activity(kind: "music")))
        #expect(registry.hasPullPage(for: activity(kind: "page")) && registry.isPullPageActivity(activity(kind: "page")))
        #expect(!registry.isPullPageActivity(nil) && !registry.isPullPageActivity(activity(kind: "music")))
        #expect(registry.pullPage(isHome: false) != nil && registry.pullPage(isHome: true) != nil)

        let homeless = IslandContentRegistry(providers: [], pullPage: StubPullPage())
        #expect(!homeless.hasPullPage(for: activity(kind: "page")) && homeless.pullPage(isHome: true) == nil)
        let off = IslandContentRegistry(providers: [], home: home, pullPage: StubPullPage(isPullPageAvailable: false))
        #expect(!off.hasPullPage(for: nil))
        #expect(!IslandContentRegistry(providers: [], home: home).hasPullPage(for: nil))
    }

    @Test("preferred size takes precedence and only it permits growth")
    func expandedSize() {
        let layout = IslandLayout(
            compactSize: IslandSize(width: 296, height: 38),
            expandedSize: IslandSize(width: 380, height: 178),
            notchWidth: 220,
            maximumExpandedSize: IslandSize(width: 456, height: 190)
        )
        let card = IslandCompactExtent(leading: 24, trailing: 24, bottom: 58)
        let largeExtent = IslandCompactExtent(leading: 100, trailing: 100, bottom: 200)
        let preferred = IslandSize(width: 480, height: 200)
        let registry = IslandContentRegistry(
            providers: [
                NamedProvider(kind: "card", name: "card", expandedExtent: card),
                NamedProvider(kind: "legacy", name: "legacy", expandedExtent: largeExtent),
                NamedProvider(kind: .monitor, name: "wide", expandedExtent: card, preferredSize: preferred),
                NamedProvider(kind: "music", name: "music", preferredSize: preferred),
                DemoIslandContentProvider(),
            ],
            home: NamedHomeProvider(name: "music", kind: "music")
        )

        #expect(registry.expandedSize(for: activity(kind: .monitor), in: layout) == IslandSize(width: 456, height: 190))
        #expect(registry.expandedSize(for: activity(kind: "card"), in: layout) == IslandSize(width: 344, height: 96))
        #expect(registry.expandedSize(for: activity(kind: "legacy"), in: layout) == IslandSize(width: 380, height: 178))
        #expect(registry.expandedSize(for: activity(kind: .demo), in: layout) == nil)
        #expect(registry.expandedSize(for: activity(kind: "unknown"), in: layout) == nil)
        #expect(registry.expandedSize(for: activity(kind: "music"), in: layout) == nil)
        #expect(registry.expandedSize(for: nil, in: layout) == nil)
        #expect(DemoIslandContentProvider().preferredExpandedSize(for: activity(kind: .demo)) == nil)
    }
}

@MainActor
private struct StubPullPage: IslandPullPageProvider {
    var pullPageActivityKind: IslandActivityKind { "page" }
    var isPullPageAvailable = true
    func pullPage() -> AnyView { AnyView(EmptyView()) }
}

@MainActor
private struct NamedHomeProvider: IslandHomeContentProvider {
    let name: String
    var kind: IslandActivityKind?

    var expandedActivityKind: IslandActivityKind? { kind }

    func home() -> AnyView { AnyView(EmptyView()) }
}

@MainActor
private struct NamedProvider: IslandContentProvider {
    let kind: IslandActivityKind
    let name: String
    private let cardExtent: IslandCompactExtent?
    private let preferredSize: IslandSize?

    init(
        kind: IslandActivityKind, name: String, expandedExtent: IslandCompactExtent? = nil,
        preferredSize: IslandSize? = nil
    ) {
        self.kind = kind
        self.name = name
        cardExtent = expandedExtent
        self.preferredSize = preferredSize
    }

    func preferredExpandedSize(for activity: IslandActivity) -> IslandSize? { preferredSize }
    func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent? { cardExtent }
    func compactLeading(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func compactTrailing(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView { AnyView(EmptyView()) }
}
