/// The island's business rules: which activity is displayed and how the island changes mode.
///
/// Pure functions over `IslandState`, shared by the Island use cases.
public struct IslandArbiter: Sendable {
    public init() {}

    /// The activity the island shows: the highest priority one, and the most recent among equals.
    public func displayedActivity(in state: IslandState) -> IslandActivity? {
        state.activities.max { lhs, rhs in
            if lhs.priority != rhs.priority {
                return lhs.priority < rhs.priority
            }
            return lhs.startedAt < rhs.startedAt
        }
    }

    /// Adds `activity`, or replaces the one with the same id. A hidden island becomes compact.
    public func present(_ activity: IslandActivity, in state: IslandState) -> IslandState {
        var activities = state.activities
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[index] = activity
        } else {
            activities.append(activity)
        }
        let mode: IslandMode = state.mode == .hidden ? .compact : state.mode
        return IslandState(mode: mode, activities: activities)
    }

    /// Removes the activity with `activityID`. When no activity is left the island hides, unless it is
    /// expanded: then it stays open on its home content until the pointer leaves.
    public func dismiss(activityID: IslandActivity.ID, in state: IslandState) -> IslandState {
        let activities = state.activities.filter { $0.id != activityID }
        guard activities.count != state.activities.count else { return state }
        guard !activities.isEmpty else {
            return state.mode == .expanded ? IslandState(mode: .expanded, activities: []) : .initial
        }
        return IslandState(mode: state.mode, activities: activities)
    }

    /// Expands the island: on its displayed activity, or on its home content when there is none.
    ///
    /// Hovering opens only an island without activities. A compact island stays compact under the
    /// pointer, so its content can react to it, and opens on a click.
    public func expand(_ state: IslandState, trigger: IslandExpansionTrigger) -> IslandState {
        if trigger == .hover, state.mode == .compact {
            return state
        }
        return IslandState(mode: .expanded, activities: state.activities)
    }

    /// Returns an expanded island to compact, or to hidden when it was showing its home content.
    public func collapse(_ state: IslandState) -> IslandState {
        guard state.mode == .expanded else { return state }
        return state.activities.isEmpty ? .initial : IslandState(mode: .compact, activities: state.activities)
    }
}
