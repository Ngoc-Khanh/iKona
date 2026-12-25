import Foundation
import IKonaDomain
import Testing

@Suite("IslandArbiter alerts")
struct IslandArbiterAlertTests {
    private let arbiter = IslandArbiter()
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    private func activity(_ id: String, kind: IslandActivityKind? = nil, priority: ActivityPriority = .low,
                          after seconds: TimeInterval = 0, alert: IslandAlertStyle? = nil,
                          preview: Bool = false) -> IslandActivity {
        IslandActivity(id: id, kind: kind ?? IslandActivityKind(id), priority: priority,
                       startedAt: start.addingTimeInterval(seconds), prefersInteractivePreview: preview,
                       alertStyle: alert)
    }

    private var music: IslandActivity { activity("music") }
    private var battery: IslandActivity { activity("battery", priority: .high, after: 10, alert: .expanded) }
    private var airPods: IslandActivity { activity("airPods", priority: .high, after: 20, alert: .compact) }
    private var volume: IslandActivity { activity("volume", priority: .high, after: 30) }
    private var monitor: IslandActivity { activity("monitor", priority: .normal, after: 15, preview: true) }

    private func state(_ activities: IslandActivity...) -> IslandState {
        activities.reduce(IslandState.initial) { arbiter.present($1, in: $0) }
    }

    @Test("an alert over an empty island opens in its style and returns to hidden")
    func emptyIsland() {
        let alerted = arbiter.present(battery, in: .initial)
        #expect(alerted.mode == .expanded)
        #expect(arbiter.dismiss(activityID: "battery", in: alerted) == .initial)
    }

    @Test("a compact island comes back compact")
    func compactIsland() {
        let alerted = arbiter.present(battery, in: state(music))
        #expect(alerted.mode == .expanded)
        #expect(alerted.interruption == IslandInterruption(mode: .compact, activityID: "music", pinnedActivityID: nil))
        #expect(arbiter.dismiss(activityID: "battery", in: alerted) == state(music))
    }

    @Test("an open island reopens on the same activity")
    func openIsland() {
        let open = arbiter.expand(state(music), trigger: .click)
        let alerted = arbiter.present(airPods, in: open)
        #expect(alerted.mode == .compact)
        #expect(arbiter.dismiss(activityID: "airPods", in: alerted) == open)
    }

    @Test("an open island comes back compact when its activity ended meanwhile")
    func openActivityEnded() {
        let session = activity("session", after: 5)
        let open = arbiter.expand(state(music, session), trigger: .click)
        let alerted = arbiter.present(airPods, in: open)
        let gone = arbiter.dismiss(activityID: "session", in: alerted)
        let after = arbiter.dismiss(activityID: "airPods", in: gone)
        #expect(after.mode == .compact)
        #expect(arbiter.displayedActivity(in: after)?.id == "music")
    }

    @Test("open home content reopens")
    func homeContent() {
        let home = arbiter.expand(.initial, trigger: .hover)
        let alerted = arbiter.present(airPods, in: home)
        #expect(alerted.mode == .compact)
        #expect(arbiter.dismiss(activityID: "airPods", in: alerted) == home)
    }

    @Test("a pinned island comes back pinned")
    func pinnedIsland() {
        let pinned = arbiter.expand(state(monitor), trigger: .click)
        #expect(pinned.pinnedActivityID == "monitor")
        let alerted = arbiter.present(battery, in: pinned)
        #expect(alerted.pinnedActivityID == nil)
        #expect(arbiter.dismiss(activityID: "battery", in: alerted) == pinned)
    }

    @Test("a newer alert replaces the older one, which shows again after it")
    func alertOverAlert() {
        let first = arbiter.present(battery, in: state(music))
        let second = arbiter.present(airPods, in: first)
        #expect(second.mode == .compact)
        #expect(second.interruption == first.interruption)
        let back = arbiter.dismiss(activityID: "airPods", in: second)
        #expect(back.mode == .expanded)
        #expect(back.interruption == first.interruption)
        #expect(arbiter.dismiss(activityID: "battery", in: back) == state(music))
    }

    @Test("a HUD shows compact over an alert, which comes back")
    func hudOverAlert() {
        let alerted = arbiter.present(battery, in: state(music))
        let hud = arbiter.present(volume, in: alerted)
        #expect(hud.mode == .compact)
        #expect(arbiter.displayedActivity(in: hud)?.id == "volume")
        #expect(arbiter.asideActivity(in: hud)?.id == "music")
        #expect(arbiter.dismiss(activityID: "volume", in: hud) == alerted)
    }

    @Test("an alert that ends under a HUD restores once the HUD leaves")
    func alertEndsUnderHud() {
        let hud = arbiter.present(volume, in: arbiter.present(battery, in: state(music)))
        let ended = arbiter.dismiss(activityID: "battery", in: hud)
        #expect(ended.mode == .compact)
        #expect(ended.interruption != nil)
        #expect(arbiter.dismiss(activityID: "volume", in: ended) == state(music))
    }

    @Test("a preview asked for during an alert wins once the alert leaves")
    func previewDuringAlert() {
        let open = arbiter.expand(state(music), trigger: .click)
        let alerted = arbiter.present(battery, in: open)
        let asked = arbiter.present(monitor, in: alerted)
        #expect(asked.mode == .expanded)
        let after = arbiter.dismiss(activityID: "battery", in: asked)
        #expect(after.mode == .compact)
        #expect(arbiter.displayedActivity(in: after)?.id == "monitor")
        #expect(after.interruption == nil)
    }

    @Test("leaving an expanded alert does not collapse it, leaving a compact one does")
    func leaving() {
        let card = arbiter.present(battery, in: state(music))
        #expect(arbiter.collapse(card) == card)
        let opened = arbiter.expand(arbiter.present(airPods, in: state(music)), trigger: .click)
        let closed = arbiter.collapse(opened)
        #expect(closed.mode == .compact)
        #expect(closed.interruption == opened.interruption)
    }

    @Test("concealment drops the return point, and a live alert opens again on reveal")
    func concealment() {
        let open = arbiter.expand(state(music), trigger: .click)
        let concealed = arbiter.conceal(arbiter.present(battery, in: open))
        #expect(concealed.interruption == nil)
        let revealed = arbiter.reveal(concealed)
        #expect(revealed.mode == .expanded)
        #expect(arbiter.dismiss(activityID: "battery", in: revealed) == state(music))
    }

    @Test("the droplet holds the highest standing activity of another kind")
    func asideChoice() {
        let session = activity("session.standing", kind: "session", priority: .background, after: 1)
        let alerted = arbiter.present(battery, in: state(session, music, monitor))
        #expect(arbiter.asideActivity(in: alerted)?.id == "monitor")
        let without = arbiter.dismiss(activityID: "monitor", in: alerted)
        #expect(arbiter.asideActivity(in: without)?.id == "music")
    }

    @Test("there is no droplet without an alert, for the alert's own kind, or over the lock screen")
    func noDroplet() {
        #expect(arbiter.asideActivity(in: state(music, monitor)) == nil)
        let session = activity("session.standing", kind: "session", priority: .background)
        let limit = activity("session.alert", kind: "session", priority: .high, after: 5, alert: .compact)
        #expect(arbiter.asideActivity(in: arbiter.present(limit, in: state(session))) == nil)
        let lock = activity("lockScreen", priority: .critical, after: 40)
        #expect(arbiter.asideActivity(in: arbiter.present(lock, in: state(music, battery))) == nil)
        #expect(arbiter.asideActivity(in: arbiter.conceal(state(music, battery))) == nil)
        #expect(arbiter.asideActivity(in: state(battery)) == nil)
    }

    @Test("an alert ending under the lock screen drops the return point")
    func alertEndsUnderLockScreen() {
        let pinned = arbiter.expand(state(monitor), trigger: .click)
        let lock = activity("lockScreen", priority: .critical, after: 40)
        let locked = arbiter.present(lock, in: arbiter.present(battery, in: pinned))
        let ended = arbiter.dismiss(activityID: "battery", in: locked)
        #expect(ended.interruption == nil)
        let unlocked = arbiter.dismiss(activityID: "lockScreen", in: ended)
        #expect(unlocked.pinnedActivityID == nil)
        #expect(unlocked.mode == .compact)
    }

    @Test("an alert that arrived under the lock screen takes over on unlock")
    func alertUnderLockScreen() {
        let lock = activity("lockScreen", priority: .critical, after: 40)
        let locked = arbiter.present(battery, in: arbiter.present(lock, in: state(music)))
        #expect(locked.interruption == nil)
        let unlocked = arbiter.dismiss(activityID: "lockScreen", in: locked)
        #expect(unlocked.mode == .expanded)
        #expect(arbiter.dismiss(activityID: "battery", in: unlocked) == state(music))
    }

    @Test("locking closes an open island, which comes back compact or hidden after unlocking")
    func lockClosesOpenIsland() {
        let lock = activity("lockScreen", priority: .critical, after: 40)
        for open in [arbiter.expand(state(music), trigger: .click), arbiter.expand(state(monitor), trigger: .click),
                     IslandState(mode: .expanded, activities: [])] {
            let locked = arbiter.present(lock, in: open)
            #expect(locked.mode == .compact && locked.pinnedActivityID == nil)
            let unlocked = arbiter.dismiss(activityID: "lockScreen", in: locked)
            #expect(unlocked == (open.activities.isEmpty ? .initial : IslandState(mode: .compact, activities: open.activities)))
        }
    }

    @Test("an alert that outlives the lock gives the island back compact")
    func alertOutlivesLockScreen() {
        let lock = activity("lockScreen", priority: .critical, after: 40)
        let notice = activity("notice", priority: .high, after: 5, alert: .compact)
        for (open, expected) in [(arbiter.expand(state(music), trigger: .click), state(music)),
                                 (IslandState(mode: .expanded, activities: []), .initial)] {
            let locked = arbiter.present(lock, in: arbiter.present(notice, in: open))
            let unlocked = arbiter.dismiss(activityID: "lockScreen", in: locked)
            #expect(arbiter.dismiss(activityID: "notice", in: unlocked) == expected)
        }
    }

    @Test("an open island goes back to hidden when everything ended during the alert")
    func everythingEnded() {
        let open = arbiter.expand(state(music), trigger: .click)
        let alerted = arbiter.present(battery, in: open)
        let gone = arbiter.dismiss(activityID: "music", in: alerted)
        #expect(arbiter.dismiss(activityID: "battery", in: gone) == .initial)
    }

    @Test("a pinned activity that ended during the alert leaves the island compact and unpinned")
    func pinnedActivityEnded() {
        let pinned = arbiter.expand(state(music, monitor), trigger: .click)
        let alerted = arbiter.present(battery, in: pinned)
        let gone = arbiter.dismiss(activityID: "monitor", in: alerted)
        #expect(arbiter.dismiss(activityID: "battery", in: gone) == state(music))
    }

    @Test("open home comes back compact when an activity started during the alert")
    func homeWithNewActivity() {
        let home = arbiter.expand(.initial, trigger: .hover)
        let alerted = arbiter.present(music, in: arbiter.present(battery, in: home))
        let after = arbiter.dismiss(activityID: "battery", in: alerted)
        #expect(after == state(music))
    }

    @Test("an update of the alert on screen does not take over again")
    func alertUpdate() {
        let opened = arbiter.expand(arbiter.present(airPods, in: state(music)), trigger: .click)
        let updated = arbiter.present(airPods, in: opened)
        #expect(updated == opened)
    }

    @Test("closing the alerts restores in one step")
    func dismissAll() {
        let both = arbiter.present(airPods, in: arbiter.present(battery, in: state(music)))
        #expect(arbiter.dismissAlerts(in: both) == state(music))
    }
}
