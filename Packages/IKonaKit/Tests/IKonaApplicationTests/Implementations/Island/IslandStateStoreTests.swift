@testable import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("IslandStateStore", .timeLimit(.minutes(1)))
struct IslandStateStoreTests {
    private let store = IslandStateStore(arbiter: IslandArbiter())

    @Test("only the explicitly pinned Monitor is keyboard eligible, until concealment, close or replacement")
    func monitorKeyboardEligibility() async {
        let monitor = IslandActivity(id: "monitor", kind: .monitor, priority: .normal, startedAt: .distantPast,
                                     prefersInteractivePreview: true)
        let notice = IslandFixtures.activity("notice", priority: .critical)
        await store.present(monitor)
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.setPointerInside(true)
        await store.expand(trigger: .hover)
        #expect((await store.currentSnapshot()).mode == .expanded)
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.expand(trigger: .click, expectedActivityID: monitor.id)
        #expect((await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.conceal()
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.reveal()
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.expand(trigger: .click, expectedActivityID: monitor.id)
        await store.present(notice)
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.dismiss(activityID: notice.id)
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
        await store.expand(trigger: .click, expectedActivityID: monitor.id)
        await store.dismiss(activityID: monitor.id)
        #expect(!(await store.currentSnapshot()).isMonitorKeyboardEligible)
    }

    @Test("a new subscriber first receives the current snapshot")
    func initialSnapshot() async {
        var snapshots = await store.snapshots().makeAsyncIterator()

        #expect(await snapshots.next() == IslandSnapshot(mode: .hidden, displayedActivity: nil))
    }

    @Test("a late subscriber starts with the latest snapshot")
    func lateSubscriber() async {
        let music = IslandFixtures.activity("music")
        await store.present(music)
        await store.expand(trigger: .click)

        var snapshots = await store.snapshots().makeAsyncIterator()
        #expect(await snapshots.next() == IslandSnapshot(mode: .expanded, displayedActivity: music))
    }

    @Test("cancelling a consumer removes its subscription")
    func cancelledSubscriber() async {
        let snapshots = await store.snapshots()
        let consumer = Task { for await _ in snapshots {} }
        #expect(await store.subscriberCount == 1)

        consumer.cancel()
        await consumer.value
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while await store.subscriberCount != 0, ContinuousClock.now < deadline {
            await Task.yield()
        }
        #expect(await store.subscriberCount == 0)
    }

    @Test("presenting an activity publishes a compact snapshot showing it")
    func presentPublishes() async {
        let music = IslandFixtures.activity("music")
        var snapshots = await store.snapshots().makeAsyncIterator()
        _ = await snapshots.next()

        await store.present(music)

        #expect(await snapshots.next() == IslandSnapshot(mode: .compact, displayedActivity: music))
    }

    @Test("every subscriber receives each change")
    func broadcast() async {
        let music = IslandFixtures.activity("music")
        var first = await store.snapshots().makeAsyncIterator()
        var second = await store.snapshots().makeAsyncIterator()
        _ = await first.next()
        _ = await second.next()

        await store.present(music)

        let expected = IslandSnapshot(mode: .compact, displayedActivity: music)
        #expect(await first.next() == expected)
        #expect(await second.next() == expected)
    }

    @Test("changes that leave the snapshot unchanged publish nothing")
    func noDuplicates() async {
        let music = IslandFixtures.activity("music", priority: .high)
        var snapshots = await store.snapshots().makeAsyncIterator()
        _ = await snapshots.next()
        await store.present(music)
        _ = await snapshots.next()

        await store.collapse()
        await store.dismiss(activityID: "unknown")
        await store.present(IslandFixtures.activity("secondary", priority: .low))
        await store.expand(trigger: .click)

        #expect(await snapshots.next() == IslandSnapshot(mode: .expanded, displayedActivity: music))
    }

    @Test("pointer exit applies only an expiry that has not been superseded", arguments: [false, true])
    func deferredExpiry(represented: Bool) async {
        let music = IslandFixtures.activity("music")
        await store.present(music)
        await store.setPointerInside(true)
        await store.dismiss(activityID: music.id, waitsForPointerExit: true)
        #expect(await store.currentSnapshot().displayedActivity == music)

        if represented { await store.present(music) }
        await store.setPointerInside(false)
        #expect(await store.currentSnapshot().displayedActivity == (represented ? music : nil))
    }

    @Test("dismissing the last activity publishes a hidden snapshot")
    func dismissHides() async {
        var snapshots = await store.snapshots().makeAsyncIterator()
        _ = await snapshots.next()
        await store.present(IslandFixtures.activity("music"))
        _ = await snapshots.next()

        await store.dismiss(activityID: "music")

        #expect(await snapshots.next() == IslandSnapshot(mode: .hidden, displayedActivity: nil))
    }

    @Test("concealing publishes a hidden snapshot that still names the activity, and revealing brings it back")
    func concealAndReveal() async {
        let music = IslandFixtures.activity("music")
        await store.present(music)
        await store.expand(trigger: .click)
        var snapshots = await store.snapshots().makeAsyncIterator()
        _ = await snapshots.next()

        await store.conceal()
        #expect(await snapshots.next() == IslandSnapshot(mode: .hidden, displayedActivity: music, isConcealed: true))

        await store.reveal()
        #expect(await snapshots.next() == IslandSnapshot(mode: .compact, displayedActivity: music))
    }

    @Test("activating or reopening Monitor under the pointer requires an exit and re-entry", arguments: [false, true])
    func monitorNeedsFreshHover(reopening: Bool) async {
        let monitor = IslandFixtures.monitor
        if reopening {
            await store.present(monitor)
            await store.expand(trigger: .click)
        }
        await store.setPointerInside(true)
        await store.present(monitor)
        await store.expand(trigger: .hover)
        #expect(await store.currentSnapshot().mode == .compact)

        await store.setPointerInside(false)
        await store.setPointerInside(true)
        await store.expand(trigger: .hover)
        #expect(await store.currentSnapshot().mode == .expanded)

        await store.dismiss(activityID: monitor.id)
        #expect(await store.currentSnapshot().displayedActivity == nil)
    }

    @Test("losing a pin to preemption stays expanded only while the pointer is inside", arguments: [false, true])
    func preemptionDropsPin(pointerInside: Bool) async {
        let monitor = IslandFixtures.monitor
        let critical = IslandFixtures.activity("critical", priority: .critical)
        await store.present(monitor)
        await store.setPointerInside(true)
        await store.expand(trigger: .click)
        if !pointerInside {
            await store.setPointerInside(false)
            await store.collapse()
        }
        let pinned = await store.currentSnapshot()
        #expect(pinned.mode == .expanded)

        let expectedMode: IslandMode = pointerInside ? .expanded : .compact
        await store.present(critical)
        #expect(await store.currentSnapshot() == IslandSnapshot(
            mode: expectedMode, displayedActivity: critical, isPointerInside: pointerInside,
            monitorPresentationRevision: pinned.monitorPresentationRevision + 1
        ))
        await store.dismiss(activityID: critical.id)
        #expect(await store.currentSnapshot() == IslandSnapshot(
            mode: expectedMode, displayedActivity: monitor, isPointerInside: pointerInside,
            monitorPresentationRevision: pinned.monitorPresentationRevision + 2
        ))
        if pointerInside {
            await store.setPointerInside(false)
            await store.collapse()
            #expect(await store.currentSnapshot().mode == .compact)
        }
    }

    @Test("a header action for a replaced activity does not reopen the island")
    func staleHeaderClick() async throws {
        let music = IslandFixtures.activity("music", priority: .low)
        let monitor = IslandFixtures.monitor
        let expand = DefaultExpandIslandUseCase(islandStateStore: store)
        await store.present(music)
        await store.present(monitor)
        await store.setPointerInside(true)
        await store.expand(trigger: .hover)
        await store.dismiss(activityID: monitor.id)

        try await expand.execute(ExpandIslandCommand(trigger: .click, expectedActivityID: monitor.id))
        #expect(await store.currentSnapshot().mode == .compact)
        try await expand.execute(ExpandIslandCommand(trigger: .click, expectedActivityID: music.id))
        #expect(await store.currentSnapshot().mode == .expanded)
    }

    @Test("an old hover cannot open Monitor across a visibility or pointer transition", arguments: [false, true])
    func staleHoverRevision(concealAndReveal: Bool) async {
        await store.present(IslandFixtures.monitor)
        let revision = await store.setPointerInside(true)
        if concealAndReveal {
            await store.conceal()
            await store.reveal()
        } else {
            await store.setPointerInside(false)
            await store.expand(trigger: .hover, expectedHoverRevision: revision)
            #expect(await store.currentSnapshot().mode == .compact)
            await store.setPointerInside(true)
        }

        await store.expand(trigger: .hover, expectedHoverRevision: revision)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test(arguments: [false, true])
    func queuedMonitorFirstWinsCompactAndRequiresFreshHover(concealed: Bool) async {
        let critical = IslandFixtures.activity("critical", priority: .critical)
        await store.present(critical)
        await store.setPointerInside(true)
        await store.expand(trigger: .click)
        if concealed { await store.conceal() }
        await store.present(IslandFixtures.monitor)
        if concealed { await store.reveal(); await store.expand(trigger: .click) }
        #expect(await store.currentSnapshot().displayedActivity == critical)
        #expect(await store.currentSnapshot().mode == .expanded)

        await store.dismiss(activityID: critical.id)
        #expect(await store.currentSnapshot().displayedActivity == IslandFixtures.monitor)
        #expect(await store.currentSnapshot().mode == .compact)
        await store.expand(trigger: .hover)
        #expect(await store.currentSnapshot().mode == .compact)
        await store.setPointerInside(false, isFromMovement: false)
        await store.setPointerInside(true)
        await store.expand(trigger: .hover)
        #expect(await store.currentSnapshot().mode == .compact)
        await store.setPointerInside(false)
        await store.setPointerInside(true)
        await store.expand(trigger: .hover)
        #expect(await store.currentSnapshot().mode == .expanded)
    }

    @Test func pendingMonitorWinsOnRevealWithoutOpeningUnderParkedPointer() async {
        await store.setPointerInside(true)
        await store.conceal()
        await store.present(IslandFixtures.monitor)
        await store.reveal()
        await store.expand(trigger: .hover)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test func dismissingQueuedMonitorLeavesItsBlockerExpanded() async {
        let critical = IslandFixtures.activity("critical", priority: .critical)
        await store.present(critical)
        await store.expand(trigger: .click)
        await store.present(IslandFixtures.monitor)
        await store.dismiss(activityID: IslandFixtures.monitor.id)
        #expect(await store.currentSnapshot().displayedActivity == critical)
        #expect(await store.currentSnapshot().mode == .expanded)
        await store.dismiss(activityID: critical.id)
        #expect(await store.currentSnapshot().displayedActivity == nil)
    }

    @Test("an activity presented while concealed shows only once revealed")
    func presentWhileConcealed() async {
        let battery = IslandFixtures.activity("battery")
        await store.conceal()

        await store.present(battery)
        #expect(await store.currentSnapshot() == IslandSnapshot(mode: .hidden, displayedActivity: battery, isConcealed: true))

        await store.reveal()
        #expect(await store.currentSnapshot() == IslandSnapshot(mode: .compact, displayedActivity: battery))
    }
}
