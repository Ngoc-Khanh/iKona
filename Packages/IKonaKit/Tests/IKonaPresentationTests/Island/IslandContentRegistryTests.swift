import IKonaDomain
import IKonaPresentation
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

    private func activity(kind: IslandActivityKind) -> IslandActivity {
        IslandActivity(id: "\(kind)", kind: kind, priority: .normal, startedAt: .distantPast)
    }

    @Test("expanded content sits below the notch unless its provider lays it out around the notch")
    func surroundsNotchDefault() {
        #expect(!NamedProvider(kind: "music", name: "first").expandedContentSurroundsNotch)
    }

    @Test("an activity whose provider asks for it gets a smaller expanded island; others, home, none keep the standard")
    func expandedSize() {
        let layout = IslandLayout(
            compactSize: IslandSize(width: 296, height: 38),
            expandedSize: IslandSize(width: 380, height: 178),
            notchWidth: 220
        )
        let card = IslandCompactExtent(leading: 24, trailing: 24, bottom: 58)
        let registry = IslandContentRegistry(
            providers: [
                NamedProvider(kind: "card", name: "card", expandedExtent: card),
                NamedProvider(kind: "music", name: "music", expandedExtent: card),
                NamedProvider(kind: "plain", name: "plain"),
            ],
            home: NamedHomeProvider(name: "music", kind: "music")
        )

        #expect(registry.expandedSize(for: activity(kind: "card"), in: layout) == IslandSize(width: 344, height: 96))
        #expect(registry.expandedSize(for: activity(kind: "plain"), in: layout) == nil)
        #expect(registry.expandedSize(for: activity(kind: "music"), in: layout) == nil)
        #expect(registry.expandedSize(for: nil, in: layout) == nil)
        #expect(DemoIslandContentProvider().expandedExtent(for: activity(kind: .demo)) == nil)
    }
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
    var cardExtent: IslandCompactExtent?

    init(kind: IslandActivityKind, name: String, expandedExtent: IslandCompactExtent? = nil) {
        self.kind = kind
        self.name = name
        cardExtent = expandedExtent
    }

    func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent? { cardExtent }
    func compactLeading(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func compactTrailing(for activity: IslandActivity) -> AnyView { AnyView(EmptyView()) }
    func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView { AnyView(EmptyView()) }
}
