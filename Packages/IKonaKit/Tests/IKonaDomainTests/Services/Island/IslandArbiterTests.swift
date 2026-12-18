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

    @Test("hovering a compact island leaves it compact, so its content can react to the pointer")
    func hoverKeepsCompact() {
        let state = IslandState(mode: .compact, activities: [activity("music")])

        #expect(arbiter.expand(state, trigger: .hover) == state)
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
}
