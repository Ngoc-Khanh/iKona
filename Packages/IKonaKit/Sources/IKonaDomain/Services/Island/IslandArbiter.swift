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

    /// Adds `activity`, or replaces the one with the same id. A hidden island becomes compact, as does
    /// an opted-in activity explicitly presented on top. The lock closes an open island, which does not reopen
    /// afterwards. A concealed island stays hidden.
    public func present(_ activity: IslandActivity, in state: IslandState) -> IslandState {
        let state = activity.kind == .lockScreen ? closingForLock(state) : state
        var activities = state.activities
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[index] = activity
        } else {
            activities.append(activity)
        }
        var pending = state.pendingPreviewIDs
        if activity.prefersInteractivePreview { pending.insert(activity.id) }
        else { pending.remove(activity.id) }
        let mode: IslandMode = state.mode == .hidden && !state.isConcealed ? .compact : state.mode
        let updated = IslandState(mode: mode, activities: activities, isConcealed: state.isConcealed,
                                  pendingPreviewIDs: pending, interruption: state.interruption)
        return resolve(from: state, to: updated)
    }

    /// Removes an activity. Closing a displayed preview returns to compact or hidden; other
    /// dismissals keep the current mode, except that an empty compact island hides.
    public func dismiss(activityID: IslandActivity.ID, in state: IslandState) -> IslandState {
        let activities = state.activities.filter { $0.id != activityID }
        guard activities.count != state.activities.count else { return state }
        let pending = state.pendingPreviewIDs.subtracting([activityID])
        let closesPreview = displayedActivity(in: state).map { $0.id == activityID && $0.prefersInteractivePreview } == true
        if activities.isEmpty, !state.isConcealed, state.interruption == nil,
           closesPreview || state.mode != .expanded { return .initial }
        let mode: IslandMode = closesPreview && !state.isConcealed ? .compact : state.mode
        return resolve(from: state, to: IslandState(mode: mode, activities: activities, isConcealed: state.isConcealed,
                                                    pendingPreviewIDs: pending, interruption: state.interruption))
    }

    /// Hover previews the displayed activity, or home content when there is none, but never opens the lock.
    /// A click also pins an activity that opted in, including when it is already previewing.
    public func expand(_ state: IslandState, trigger: IslandExpansionTrigger) -> IslandState {
        guard !state.isConcealed else { return state }
        let displayed = displayedActivity(in: state)
        if trigger == .hover, displayed?.kind == .lockScreen { return state }
        let interactiveID = displayed?.prefersInteractivePreview == true ? displayed?.id : nil
        return IslandState(
            mode: .expanded, activities: state.activities,
            pinnedActivityID: trigger == .click ? interactiveID : state.pinnedActivityID,
            pendingPreviewIDs: state.pendingPreviewIDs, interruption: state.interruption
        )
    }

    /// On pointer exit, closes an unpinned expanded island to compact, or hides its home content.
    /// An alert that opened the island by itself stays open; its own timer ends it.
    public func collapse(_ state: IslandState) -> IslandState {
        guard state.mode == .expanded, state.pinnedActivityID == nil,
              displayedActivity(in: state)?.alertStyle != .expanded else { return state }
        return state.activities.isEmpty ? .initial : IslandState(
            mode: .compact, activities: state.activities,
            pendingPreviewIDs: state.pendingPreviewIDs, interruption: state.interruption
        )
    }

    /// Hides the island while something covers its screen, keeping its activities.
    public func conceal(_ state: IslandState) -> IslandState {
        IslandState(mode: .hidden, activities: state.activities, isConcealed: true,
                    pendingPreviewIDs: state.pendingPreviewIDs)
    }

    /// Brings a concealed island back: compact on its displayed activity, or hidden when it has none. An
    /// island that was expanded does not reopen, but a live alert takes over again in its own style.
    public func reveal(_ state: IslandState) -> IslandState {
        guard state.isConcealed else { return state }
        guard !state.activities.isEmpty else { return .initial }
        let compact = IslandState(mode: .compact, activities: state.activities,
                                  pendingPreviewIDs: state.pendingPreviewIDs)
        // A live alert takes over again, over what would have been there without it.
        let standing = IslandState(mode: .compact, activities: state.activities.filter { $0.alertStyle == nil },
                                   pendingPreviewIDs: state.pendingPreviewIDs)
        return resolve(from: standing, to: compact)
    }

    /// Closes an open island, and the one a live alert would give back.
    private func closingForLock(_ state: IslandState) -> IslandState {
        IslandState(mode: state.mode == .expanded ? .compact : state.mode, activities: state.activities,
                    isConcealed: state.isConcealed, pendingPreviewIDs: state.pendingPreviewIDs,
                    interruption: state.interruption.map {
                        IslandInterruption(mode: .compact, activityID: $0.activityID, pinnedActivityID: nil)
                    })
    }

    private func resolve(from previous: IslandState, to updated: IslandState) -> IslandState {
        guard !updated.isConcealed else { return updated }
        if let displayed = displayedActivity(in: updated), updated.pendingPreviewIDs.contains(displayed.id) {
            return IslandState(mode: .compact, activities: updated.activities,
                               pendingPreviewIDs: updated.pendingPreviewIDs.subtracting([displayed.id]))
        }
        return settlingAlerts(from: previous, in: preservingPin(from: previous, in: updated))
    }

    private func preservingPin(from previous: IslandState, in updated: IslandState) -> IslandState {
        guard let pinnedID = previous.pinnedActivityID,
              let displayed = displayedActivity(in: updated), displayed.id == pinnedID,
              displayed.prefersInteractivePreview else { return updated }
        return IslandState(mode: updated.mode, activities: updated.activities, pinnedActivityID: pinnedID,
                           pendingPreviewIDs: updated.pendingPreviewIDs, interruption: updated.interruption)
    }
}
