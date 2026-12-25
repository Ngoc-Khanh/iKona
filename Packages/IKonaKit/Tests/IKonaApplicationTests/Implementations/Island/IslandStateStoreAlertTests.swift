import Foundation
@testable import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("IslandStateStore alerts")
struct IslandStateStoreAlertTests {
    private let store = IslandStateStore(arbiter: IslandArbiter())
    private let music = IslandActivity(
        id: "music", kind: "music", priority: .low, startedAt: Date(timeIntervalSinceReferenceDate: 0)
    )
    private let card = IslandActivity(
        id: "battery", kind: "battery", priority: .high,
        startedAt: Date(timeIntervalSinceReferenceDate: 10), alertStyle: .expanded
    )

    @Test("a restored open island collapses when the pointer is no longer over it")
    func restoresCompactOutside() async {
        await store.present(music)
        await store.expand(trigger: .click)
        await store.present(card)
        await store.dismiss(activityID: card.id)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("a restored open island stays open under the pointer")
    func restoresOpenInside() async {
        await store.present(music)
        await store.setPointerInside(true)
        await store.expand(trigger: .click)
        await store.present(card)
        await store.dismiss(activityID: card.id)
        #expect(await store.currentSnapshot().mode == .expanded)
    }

    private var compactAlert: IslandActivity {
        IslandActivity(id: "airPods", kind: "airPods", priority: .high,
                       startedAt: Date(timeIntervalSinceReferenceDate: 10), alertStyle: .compact)
    }

    /// Open music under the pointer, then an alert whose smaller outline no longer covers the still pointer.
    private func shrinkAway(_ alert: IslandActivity) async {
        await store.present(music)
        await store.setPointerInside(true)
        await store.expand(trigger: .click)
        await store.present(alert)
        await store.setPointerInside(false, isFromMovement: false)
    }

    @Test("an alert that shrinks away from a still pointer gives back the open island",
          arguments: [IslandAlertStyle.expanded, .compact])
    func restoresOpenAfterResizeExit(style: IslandAlertStyle) async {
        let alert = style == .expanded ? card : compactAlert
        await shrinkAway(alert)
        await store.dismiss(activityID: alert.id)
        #expect(await store.currentSnapshot().mode == .expanded)
    }

    @Test("a pointer that was never back inside the restored island closes it once it moves")
    func movementAfterRestoreCollapses() async {
        await shrinkAway(card)
        await store.dismiss(activityID: card.id)
        await store.setPointerInside(false)
        #expect(await store.currentSnapshot().mode == .expanded)
        await store.collapse()
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("a pointer back inside the restored island closes it when it leaves")
    func reentryThenExitCollapses() async {
        await shrinkAway(card)
        await store.dismiss(activityID: card.id)
        await store.setPointerInside(true, isFromMovement: false)
        #expect(await store.currentSnapshot().mode == .expanded)
        await store.setPointerInside(false)
        await store.collapse()
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("a pointer that moves away while the alert is up gets a compact island back",
          arguments: [IslandAlertStyle.expanded, .compact])
    func movementDuringAlert(style: IslandAlertStyle) async {
        let alert = style == .expanded ? card : compactAlert
        await shrinkAway(alert)
        await store.setPointerInside(false)
        await store.dismiss(activityID: alert.id)
        await store.collapse()
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("a pinned island comes back pinned with the pointer outside")
    func pinnedRestoreOutside() async {
        let monitor = IslandFixtures.monitor
        await store.present(monitor)
        await store.expand(trigger: .click)
        await store.present(card)
        await store.dismiss(activityID: card.id)
        let snapshot = await store.currentSnapshot()
        #expect(snapshot.mode == .expanded)
        #expect(snapshot.pinnedActivityID == monitor.id)
    }

    @Test("open home comes back under the pointer and hides once the pointer has left",
          arguments: [false, true])
    func restoresOpenHome(leaves: Bool) async {
        await store.setPointerInside(true)
        await store.expand(trigger: .hover)
        await store.present(card)
        if leaves { await store.setPointerInside(false) }
        await store.dismiss(activityID: card.id)
        if leaves { await store.collapse() }
        let snapshot = await store.currentSnapshot()
        #expect(snapshot.mode == (leaves ? .hidden : .expanded))
        #expect(snapshot.displayedActivity == nil)
    }

    @Test("concealing during an alert drops the return point; the alert takes over again on reveal")
    func concealThenReveal() async {
        await store.present(music)
        await store.setPointerInside(true)
        await store.expand(trigger: .click)
        await store.present(card)
        await store.conceal()
        #expect(await store.currentSnapshot().asideActivity == nil)
        await store.reveal()
        let revealed = await store.currentSnapshot()
        #expect(revealed.mode == .expanded)
        #expect(revealed.asideActivity == music)
        await store.dismiss(activityID: card.id)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("an alert ending under the lock screen does not reopen a pinned island on unlock",
          arguments: [false, true])
    func unlockAfterAlert(alerted: Bool) async {
        let lock = IslandFixtures.activity("lockScreen", priority: .critical)
        await store.present(IslandFixtures.monitor)
        await store.expand(trigger: .click)
        if alerted { await store.present(card) }
        await store.present(lock)
        if alerted { await store.dismiss(activityID: card.id) }
        await store.dismiss(activityID: lock.id)
        let snapshot = await store.currentSnapshot()
        #expect(snapshot.mode == .compact)
        #expect(snapshot.pinnedActivityID == nil)
    }

    @Test("publishes the aside activity and closes the alerts")
    func publishesAside() async {
        await store.present(music)
        await store.present(card)
        #expect(await store.currentSnapshot().asideActivity == music)
        await store.dismissAlerts()
        let snapshot = await store.currentSnapshot()
        #expect(snapshot.asideActivity == nil)
        #expect(snapshot.displayedActivity == music)
    }

    @Test("a pointer resting on the card holds it")
    func pointerHoldsCard() async {
        await store.present(music)
        await store.present(card)
        await store.setPointerInside(true)
        await store.dismiss(activityID: card.id, waitsForPointerExit: true)
        #expect(await store.currentSnapshot().displayedActivity == card)
        await store.setPointerInside(false)
        await store.collapse()
        let snapshot = await store.currentSnapshot()
        #expect(snapshot.displayedActivity == music)
        #expect(snapshot.mode == .compact)
    }

    @Test("a card whose time runs out within the grace waits for its end")
    func expiryWithinGrace() async {
        await store.present(music)
        await store.present(card)
        await store.setPointerInside(true)
        await store.setPointerInside(false)
        await store.dismiss(activityID: card.id, waitsForPointerExit: true)
        #expect(await store.currentSnapshot().displayedActivity == card)
        await store.collapse()
        #expect(await store.currentSnapshot().displayedActivity == music)
        #expect(await store.currentSnapshot().mode == .compact)
    }

    @Test("closing the alerts does not wait for the pointer")
    func dismissAlertsIgnoresHold() async {
        await store.present(music)
        await store.present(card)
        await store.setPointerInside(true)
        await store.dismiss(activityID: card.id, waitsForPointerExit: true)
        await store.dismissAlerts()
        #expect(await store.currentSnapshot().displayedActivity == music)
    }
}
