/// An alert takes the island over, and the island is given back when the last alert leaves.
extension IslandArbiter {
    /// The standing activity waiting in the droplet while an alert is alive.
    public func asideActivity(in state: IslandState) -> IslandActivity? {
        // Only the lock screen is critical; it has no droplet.
        guard !state.isConcealed, let shown = displayedActivity(in: state),
              shown.priority < .critical else { return nil }
        let alertKinds = Set(state.activities.filter { $0.alertStyle != nil }.map(\.kind))
        guard !alertKinds.isEmpty else { return nil }
        let candidates = state.activities.filter {
            $0.priority < .high && !alertKinds.contains($0.kind) && $0.kind != shown.kind
        }
        return displayedActivity(in: IslandState(mode: state.mode, activities: candidates))
    }

    /// Removes every alert, which gives the island back.
    public func dismissAlerts(in state: IslandState) -> IslandState {
        state.activities.filter { $0.alertStyle != nil }.reduce(state) { dismiss(activityID: $1.id, in: $0) }
    }

    func settlingAlerts(from previous: IslandState, in updated: IslandState) -> IslandState {
        let shown = displayedActivity(in: updated)
        let before = displayedActivity(in: previous)
        if let interruption = previous.interruption {
            let hasAlert = updated.activities.contains { $0.alertStyle != nil }
            // A HUD over a finished alert keeps the return point until it leaves too; the lock screen does not.
            guard let shown, hasAlert || shown.priority == .high else { return restoring(interruption, in: updated) }
            guard shown.id != before?.id else { return updated }
            return takingOver(updated, for: shown, remembering: interruption)
        }
        guard let shown, shown.alertStyle != nil, shown.id != before?.id else { return updated }
        return takingOver(updated, for: shown, remembering: IslandInterruption(
            mode: previous.mode, activityID: before?.id, pinnedActivityID: previous.pinnedActivityID
        ))
    }

    private func takingOver(_ state: IslandState, for activity: IslandActivity,
                            remembering interruption: IslandInterruption) -> IslandState {
        IslandState(mode: activity.alertStyle == .expanded ? .expanded : .compact, activities: state.activities,
                    pendingPreviewIDs: state.pendingPreviewIDs, interruption: interruption)
    }

    private func restoring(_ interruption: IslandInterruption, in state: IslandState) -> IslandState {
        guard let shown = displayedActivity(in: state) else {
            // Nothing left: reopen home content, or go back to hidden.
            return interruption.mode == .expanded && interruption.activityID == nil
                ? IslandState(mode: .expanded, activities: []) : .initial
        }
        let reopens = interruption.mode == .expanded && interruption.activityID == shown.id
        return IslandState(mode: reopens ? .expanded : .compact, activities: state.activities,
                           pinnedActivityID: reopens ? interruption.pinnedActivityID : nil,
                           pendingPreviewIDs: state.pendingPreviewIDs)
    }
}
