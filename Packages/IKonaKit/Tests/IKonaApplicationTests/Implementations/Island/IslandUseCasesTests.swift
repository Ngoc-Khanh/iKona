import Foundation
import IKonaApplication
import IKonaDomain
import Testing
import IKonaApplicationTestSupport

@Suite("Island use cases")
struct IslandUseCasesTests {
    private let store = IslandStateStore(arbiter: IslandArbiter())

    private func currentSnapshot() async -> IslandSnapshot? {
        var snapshots = await store.snapshots().makeAsyncIterator()
        return await snapshots.next()
    }

    @Test("present shows the activity on a compact island")
    func present() async throws {
        let music = IslandFixtures.activity("music")

        try await DefaultPresentIslandActivityUseCase(islandActivityRouter: store)
            .execute(PresentIslandActivityCommand(activity: music))

        #expect(await currentSnapshot() == IslandSnapshot(mode: .compact, displayedActivity: music))
    }

    @Test("dismiss removes the activity and hides an empty island")
    func dismiss() async throws {
        await store.present(IslandFixtures.activity("music"))

        try await DefaultDismissIslandActivityUseCase(islandActivityRouter: store)
            .execute(DismissIslandActivityCommand(activityID: "music"))

        #expect(await currentSnapshot() == IslandSnapshot(mode: .hidden, displayedActivity: nil))
    }

    @Test("dismissing alerts gives the island back to the standing activity")
    func dismissAlerts() async throws {
        let music = IslandFixtures.activity("music")
        await store.present(music)
        await store.present(IslandActivity(
            id: "battery", kind: "battery", priority: .high, startedAt: music.startedAt, alertStyle: .compact
        ))

        try await DefaultDismissIslandAlertsUseCase(islandActivityRouter: store).execute()

        #expect(await currentSnapshot() == IslandSnapshot(mode: .compact, displayedActivity: music))
    }

    @Test("expand and collapse switch between expanded and compact")
    func expandAndCollapse() async throws {
        await store.present(IslandFixtures.activity("music"))

        try await DefaultExpandIslandUseCase(islandStateStore: store).execute(ExpandIslandCommand(trigger: .click))
        #expect(await currentSnapshot()?.mode == .expanded)

        try await DefaultCollapseIslandUseCase(islandStateStore: store).execute()
        #expect(await currentSnapshot()?.mode == .compact)
    }

    @Test("hovering a compact island does not expand it")
    func hoverKeepsCompact() async throws {
        await store.present(IslandFixtures.activity("music"))

        try await DefaultExpandIslandUseCase(islandStateStore: store).execute(ExpandIslandCommand(trigger: .hover))
        #expect(await currentSnapshot()?.mode == .compact)
    }

    @Test("observe state streams snapshots from the store")
    func observeState() async throws {
        let result = try await DefaultObserveIslandStateUseCase(islandStateStore: store).execute()
        var snapshots = result.snapshots.makeAsyncIterator()

        #expect(await snapshots.next() == IslandSnapshot(mode: .hidden, displayedActivity: nil))
    }

    @Test("observe layout streams layouts from the window presenter")
    func observeLayout() async throws {
        let presenter = SpyIslandWindowPresenter()
        let layout = IslandLayout(
            compactSize: IslandSize(width: 320, height: 32),
            expandedSize: IslandSize(width: 420, height: 180),
            notchWidth: 200
        )

        let result = try await DefaultObserveIslandLayoutUseCase(islandWindowPresenter: presenter).execute()
        presenter.send(layout)
        var layouts = result.layouts.makeAsyncIterator()

        #expect(await layouts.next() == layout)
    }

    @Test("observe hover streams the region of the island under the pointer")
    func observeHover() async throws {
        let pointerSource = FakeIslandPointerSource()

        let result = try await DefaultObserveIslandHoverUseCase(islandPointerSource: pointerSource).execute()
        pointerSource.send(region: .leading)
        pointerSource.send(region: .center)
        pointerSource.send(region: nil)
        var changes = result.regions.makeAsyncIterator()

        #expect(await changes.next() == .leading)
        #expect(await changes.next() == .center)
        #expect(await changes.next() == .some(nil))
    }

    @Test("show demo presents the demo activity started now")
    func showDemo() async throws {
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let presentUseCase = SpyPresentIslandActivityUseCase()

        try await DefaultShowDemoIslandActivityUseCase(
            presentIslandActivityUseCase: presentUseCase,
            timeProvider: StubTimeProvider(now: now)
        ).execute()

        let expected = IslandActivity(id: "demo", kind: .demo, priority: .normal, startedAt: now)
        #expect(await presentUseCase.presented == [expected])
    }
}
