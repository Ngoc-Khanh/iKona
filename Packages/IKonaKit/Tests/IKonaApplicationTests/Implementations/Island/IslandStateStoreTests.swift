@testable import IKonaApplication
import IKonaDomain
import Testing

@Suite("IslandStateStore", .timeLimit(.minutes(1)))
struct IslandStateStoreTests {
    private let store = IslandStateStore(arbiter: IslandArbiter())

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
}
