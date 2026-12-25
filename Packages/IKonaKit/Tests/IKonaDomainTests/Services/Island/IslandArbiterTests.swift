import Foundation
import IKonaDomain
import Testing

@Suite("IslandArbiter")
struct IslandArbiterTests {
    private let arbiter = IslandArbiter()
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    private func activity(
        _ id: String,
        priority: ActivityPriority = .normal,
        startedAfter seconds: TimeInterval = 0
    ) -> IslandActivity {
        IslandActivity(id: id, kind: "test", priority: priority, startedAt: start.addingTimeInterval(seconds))
    }

    private var monitor: IslandActivity {
        IslandActivity(id: "monitor", kind: .monitor, priority: .normal, startedAt: start,
                       prefersInteractivePreview: true)
    }

    @Test("activating Monitor from expanded Music shows Monitor compact")
    func monitorStartsCompact() {
        let music = activity("music", priority: .low)
        let state = arbiter.present(monitor, in: IslandState(mode: .expanded, activities: [music]))

        #expect(state.mode == .compact)
        #expect(arbiter.displayedActivity(in: state) == monitor)
    }

    @Test("hovering Monitor previews it until the pointer leaves")
    func hoverPreviewCollapses() {
        let compact = arbiter.present(monitor, in: .initial)
        let preview = arbiter.expand(compact, trigger: .hover)

        #expect(preview.mode == .expanded)
        #expect(preview.pinnedActivityID == nil)
        #expect(arbiter.collapse(preview) == compact)
    }

    @Test("clicking Monitor pins it whether compact or already previewing", arguments: [false, true])
    func clickPins(previewFirst: Bool) {
        let compact = arbiter.present(monitor, in: .initial)
        let state = previewFirst ? arbiter.expand(compact, trigger: .hover) : compact
        let pinned = arbiter.expand(state, trigger: .click)

        #expect(pinned.mode == .expanded)
        #expect(pinned.pinnedActivityID == monitor.id)
        #expect(arbiter.collapse(pinned) == pinned)
    }

    @Test("reopening the same Monitor removes its pin and replaces its activity")
    func reopeningResetsPin() {
        let pinned = arbiter.expand(arbiter.present(monitor, in: .initial), trigger: .click)
        let reopened = arbiter.present(monitor, in: pinned)

        #expect(reopened == IslandState(mode: .compact, activities: [monitor]))
    }

    @Test("dismissing displayed Monitor closes its panel whether Music remains or not", arguments: [false, true])
    func dismissDisplayedMonitor(hasMusic: Bool) {
        let music = activity("music", priority: .low)
        let remaining = hasMusic ? [music] : []
        let compact = IslandState(mode: .compact, activities: [monitor] + remaining)
        let pinned = arbiter.expand(compact, trigger: .click)

        #expect(arbiter.dismiss(activityID: monitor.id, in: pinned) == IslandState(
            mode: hasMusic ? .compact : .hidden, activities: remaining
        ))
    }

    @Test("dismissing preempted Monitor leaves the visible activity expanded")
    func dismissPreemptedMonitor() {
        let critical = activity("critical", priority: .critical)
        let pinned = arbiter.expand(arbiter.present(monitor, in: .initial), trigger: .click)
        let preempted = arbiter.present(critical, in: pinned)

        #expect(arbiter.dismiss(activityID: monitor.id, in: preempted) == IslandState(
            mode: .expanded, activities: [critical]
        ))
    }

    @Test("concealing a pinned Monitor drops the pin but retains the activity")
    func concealClearsPin() {
        let pinned = arbiter.expand(arbiter.present(monitor, in: .initial), trigger: .click)
        let concealed = arbiter.conceal(pinned)

        #expect(concealed == IslandState(mode: .hidden, activities: [monitor], isConcealed: true))
        #expect(arbiter.reveal(concealed) == IslandState(mode: .compact, activities: [monitor]))
    }

    // MARK: - Initial state

    @Test("the initial state is hidden with no activities")
    func initialState() {
        #expect(IslandState.initial.mode == .hidden)
        #expect(IslandState.initial.activities.isEmpty)
        #expect(arbiter.displayedActivity(in: .initial) == nil)
    }

    // MARK: - Present

    @Test("presenting into a hidden island shows it compact")
    func presentShowsCompact() {
        let music = activity("music")

        let state = arbiter.present(music, in: .initial)

        #expect(state.mode == .compact)
        #expect(state.activities == [music])
    }

    @Test("presenting keeps an expanded island expanded")
    func presentKeepsExpanded() {
        let expanded = IslandState(mode: .expanded, activities: [activity("music")])

        let state = arbiter.present(activity("secondary"), in: expanded)

        #expect(state.mode == .expanded)
    }

    @Test("presenting an activity with a known id replaces it")
    func presentReplacesSameID() {
        let original = activity("first", priority: .normal)
        let updated = activity("first", priority: .high, startedAfter: 5)

        let state = arbiter.present(updated, in: arbiter.present(original, in: .initial))

        #expect(state.activities == [updated])
    }

    // MARK: - Arbitration

    @Test("the highest priority activity is displayed")
    func highestPriorityWins() {
        var state = IslandState.initial
        state = arbiter.present(activity("music", priority: .normal, startedAfter: 10), in: state)
        state = arbiter.present(activity("battery", priority: .critical), in: state)
        state = arbiter.present(activity("higher", priority: .high, startedAfter: 20), in: state)

        #expect(arbiter.displayedActivity(in: state)?.id == "battery")
    }

    @Test("between equal priorities the most recent activity is displayed")
    func mostRecentWinsTie() {
        var state = IslandState.initial
        state = arbiter.present(activity("older", startedAfter: 1), in: state)
        state = arbiter.present(activity("newer", startedAfter: 2), in: state)

        #expect(arbiter.displayedActivity(in: state)?.id == "newer")
    }

    // MARK: - Dismiss

    @Test("dismissing the last activity hides the island")
    func dismissLastHides() {
        let state = arbiter.dismiss(activityID: "music", in: arbiter.present(activity("music"), in: .initial))

        #expect(state == .initial)
    }

    @Test("dismissing the last activity of an expanded island keeps it expanded on its home content")
    func dismissLastWhileExpanded() {
        let state = IslandState(mode: .expanded, activities: [activity("music")])

        #expect(arbiter.dismiss(activityID: "music", in: state) == IslandState(mode: .expanded, activities: []))
    }

    @Test("dismissing one of several activities keeps the island visible")
    func dismissOneOfSeveral() {
        var state = IslandState(mode: .expanded, activities: [activity("music"), activity("timer")])

        state = arbiter.dismiss(activityID: "music", in: state)

        #expect(state.mode == .expanded)
        #expect(state.activities.map(\.id) == ["timer"])
    }

    @Test("dismissing an unknown activity changes nothing")
    func dismissUnknown() {
        let state = IslandState(mode: .compact, activities: [activity("music")])

        #expect(arbiter.dismiss(activityID: "unknown", in: state) == state)
    }

    // MARK: - Expand and collapse

    @Test("a click expands a compact island")
    func clickExpandsCompact() {
        let state = IslandState(mode: .compact, activities: [activity("music")])

        #expect(arbiter.expand(state, trigger: .click).mode == .expanded)
    }

    @Test("hovering or clicking an island without activities opens its home content", arguments: [
        IslandExpansionTrigger.hover, .click,
    ])
    func expandEmpty(trigger: IslandExpansionTrigger) {
        #expect(arbiter.expand(.initial, trigger: trigger) == IslandState(mode: .expanded, activities: []))
    }

    @Test("presenting into the expanded home content keeps the island expanded")
    func presentIntoHome() {
        let state = arbiter.present(activity("music"), in: IslandState(mode: .expanded, activities: []))

        #expect(state.mode == .expanded)
        #expect(arbiter.displayedActivity(in: state)?.id == "music")
    }

    @Test("collapsing an expanded island makes it compact")
    func collapseExpanded() {
        let state = IslandState(mode: .expanded, activities: [activity("music")])

        #expect(arbiter.collapse(state).mode == .compact)
    }

    @Test("collapsing the expanded home content hides the island")
    func collapseHome() {
        #expect(arbiter.collapse(IslandState(mode: .expanded, activities: [])) == .initial)
    }

    @Test("collapsing a hidden or compact island changes nothing")
    func collapseNotExpanded() {
        let compact = IslandState(mode: .compact, activities: [activity("music")])

        #expect(arbiter.collapse(compact) == compact)
        #expect(arbiter.collapse(.initial) == .initial)
    }

    // MARK: - Conceal

    @Test("concealing hides an expanded island and keeps its activities")
    func concealExpanded() {
        let music = activity("music")

        let state = arbiter.conceal(IslandState(mode: .expanded, activities: [music]))

        #expect(state == IslandState(mode: .hidden, activities: [music], isConcealed: true))
    }

    @Test("a concealed island stays hidden when an activity is presented")
    func presentWhileConcealed() {
        let battery = activity("battery")

        let state = arbiter.present(battery, in: arbiter.conceal(.initial))

        #expect(state == IslandState(mode: .hidden, activities: [battery], isConcealed: true))
    }

    @Test("a concealed island does not open on a click or hover")
    func expandWhileConcealed() {
        let concealed = arbiter.conceal(IslandState(mode: .compact, activities: [activity("music")]))

        #expect(arbiter.expand(concealed, trigger: .click) == concealed)
        #expect(arbiter.expand(concealed, trigger: .hover) == concealed)
        #expect(arbiter.expand(arbiter.conceal(.initial), trigger: .hover) == arbiter.conceal(.initial))
    }

    @Test("dismissing the last activity keeps the island concealed")
    func dismissWhileConcealed() {
        let concealed = arbiter.conceal(IslandState(mode: .compact, activities: [activity("music")]))

        #expect(arbiter.dismiss(activityID: "music", in: concealed) == arbiter.conceal(.initial))
    }

    @Test("revealing shows the remaining activity compact, not expanded")
    func revealWithActivity() {
        let music = activity("music")
        let concealed = arbiter.conceal(IslandState(mode: .expanded, activities: [music]))

        #expect(arbiter.reveal(concealed) == IslandState(mode: .compact, activities: [music]))
    }

    @Test("revealing an island without activities leaves it hidden")
    func revealWithoutActivity() {
        #expect(arbiter.reveal(arbiter.conceal(.initial)) == .initial)
    }

    @Test("revealing an island that is not concealed changes nothing")
    func revealNotConcealed() {
        let expanded = IslandState(mode: .expanded, activities: [activity("music")])

        #expect(arbiter.reveal(expanded) == expanded)
    }

    @Test("concealing twice changes nothing")
    func concealTwice() {
        let concealed = arbiter.conceal(IslandState(mode: .compact, activities: [activity("music")]))

        #expect(arbiter.conceal(concealed) == concealed)
    }
}
