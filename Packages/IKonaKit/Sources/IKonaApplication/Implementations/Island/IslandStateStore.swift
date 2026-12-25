import IKonaDomain

/// The island's current state, shared by the Island use cases.
///
/// Applies `IslandArbiter` to every change and publishes an `IslandSnapshot` to each subscriber when
/// the snapshot changes.
public actor IslandStateStore {
    private let arbiter: IslandArbiter
    private var state = IslandState.initial
    private var isPointerInside = false
    /// The last exit came from the island resizing under a still pointer, which has not moved off it.
    private var exitWasResize = false
    /// The pointer has just left the open island, which stays as it is until `collapse()` or its return.
    private(set) var isAwaitingCollapse = false
    private var needsFreshHover = false
    private var hoverRevision: UInt64 = 0
    private var monitorPresentationRevision: UInt64 = 0
    private var deferredDismissal: IslandActivity.ID?
    private var continuations: [Int: AsyncStream<IslandSnapshot>.Continuation] = [:]
    private var nextSubscriberID = 0

    internal var subscriberCount: Int { continuations.count }

    public init(arbiter: IslandArbiter) {
        self.arbiter = arbiter
    }

    /// The current snapshot first, then every change. Each call returns a new stream.
    public func snapshots() -> AsyncStream<IslandSnapshot> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandSnapshot.self)
        let subscriberID = nextSubscriberID
        nextSubscriberID += 1
        continuations[subscriberID] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(subscriberID) }
        }
        continuation.yield(snapshot)
        return stream
    }

    public func currentSnapshot() -> IslandSnapshot { snapshot }

    public func present(_ activity: IslandActivity) {
        if deferredDismissal == activity.id { deferredDismissal = nil }
        update(arbiter.present(activity, in: state), previewRequest: activity.prefersInteractivePreview ? activity.id : nil)
        // An expired activity preempted by another is no longer under the pointer.
        if let deferredDismissal, snapshot.displayedActivity?.id != deferredDismissal {
            dismiss(activityID: deferredDismissal)
        }
    }

    public func dismiss(activityID: IslandActivity.ID, waitsForPointerExit: Bool = false) {
        if waitsForPointerExit, isPointerInside || isAwaitingCollapse, snapshot.displayedActivity?.id == activityID {
            deferredDismissal = activityID
            return
        }
        if deferredDismissal == activityID { deferredDismissal = nil }
        update(arbiter.dismiss(activityID: activityID, in: state))
    }

    /// Closes every alert at once, even one the pointer is holding.
    public func dismissAlerts() {
        if let id = deferredDismissal, state.activities.contains(where: { $0.id == id && $0.alertStyle != nil }) {
            deferredDismissal = nil
        }
        update(arbiter.dismissAlerts(in: state))
    }

    /// Updates the pointer and captures the revision for any hover scheduled by this event. A pointer that
    /// moves off the open island leaves it waiting for `collapse()`.
    @discardableResult
    func setPointerInside(_ inside: Bool, isFromMovement: Bool = true) -> UInt64 {
        if !inside, isFromMovement { needsFreshHover = false }
        guard inside != isPointerInside else {
            // Real movement after a resize reported the exit: the pointer has left, so close what a restore
            // kept open. It may never come back inside, so no later exit would.
            if !inside, isFromMovement, exitWasResize {
                exitWasResize = false
                isAwaitingCollapse = state.mode == .expanded
            }
            return hoverRevision
        }
        let previous = snapshot
        isPointerInside = inside
        // Resizing or moving the island under the cursor is not a fresh pointer entry or exit.
        if !isFromMovement { needsFreshHover = true }
        exitWasResize = !inside && !isFromMovement
        isAwaitingCollapse = !inside && isFromMovement && state.mode == .expanded
        if !inside {
            hoverRevision &+= 1
            if !isAwaitingCollapse { applyDeferredDismissal() }
        }
        publishChange(from: previous)
        return hoverRevision
    }

    public func expand(
        trigger: IslandExpansionTrigger,
        expectedHoverRevision: UInt64? = nil,
        expectedActivityID: IslandActivity.ID? = nil
    ) {
        let displayed = snapshot.displayedActivity
        if let expectedActivityID, displayed?.id != expectedActivityID { return }
        // Only a pointer that came to this activity previews it, not one it appeared or grew under.
        if trigger == .hover, displayed != nil {
            guard isPointerInside, !needsFreshHover else { return }
            if let expectedHoverRevision, expectedHoverRevision != hoverRevision { return }
        }
        update(arbiter.expand(state, trigger: trigger))
    }

    public func collapse() {
        let previous = snapshot
        if isAwaitingCollapse {
            isAwaitingCollapse = false
            applyDeferredDismissal()
        }
        apply(arbiter.collapse(state))
        publishChange(from: previous)
    }

    public func conceal() {
        update(arbiter.conceal(state))
    }

    public func reveal() {
        update(arbiter.reveal(state))
    }

    private var snapshot: IslandSnapshot {
        IslandSnapshot(
            mode: state.mode, displayedActivity: arbiter.displayedActivity(in: state),
            isPointerInside: isPointerInside, isConcealed: state.isConcealed, pinnedActivityID: state.pinnedActivityID,
            monitorPresentationRevision: monitorPresentationRevision,
            asideActivity: arbiter.asideActivity(in: state)
        )
    }

    private func applyDeferredDismissal() {
        guard let deferredDismissal else { return }
        self.deferredDismissal = nil
        apply(arbiter.dismiss(activityID: deferredDismissal, in: state))
    }

    private func update(_ newState: IslandState, previewRequest: IslandActivity.ID? = nil) {
        let previous = snapshot
        apply(newState, previewRequest: previewRequest)
        publishChange(from: previous)
    }

    private func apply(_ newState: IslandState, previewRequest: IslandActivity.ID? = nil) {
        if newState.mode == .compact, !newState.isConcealed, let displayed = arbiter.displayedActivity(in: newState),
           displayed.prefersInteractivePreview,
           displayed.id == previewRequest || state.pendingPreviewIDs.contains(displayed.id) {
            // An activation that just won needs real pointer motion, even if a synthetic exit ran earlier.
            needsFreshHover = needsFreshHover || isPointerInside
            hoverRevision &+= 1
        }
        let restored = state.interruption != nil && newState.interruption == nil
        // A restored hover-opened island, or a preempted pin, cannot rely on a later pointer exit
        // if the pointer is already outside. An alert that shrank away from it is not such an exit, and a
        // pointer that has just left still has its grace.
        if !isPointerInside, !isAwaitingCollapse,
           (restored && !exitWasResize) || (state.pinnedActivityID != nil && newState.pinnedActivityID == nil) {
            state = arbiter.collapse(newState)
        } else {
            state = newState
        }
    }

    private func publishChange(from previous: IslandSnapshot) {
        let next = snapshot
        let monitor = visibleMonitor(in: next)
        let previousMonitor = visibleMonitor(in: previous)
        if monitor != previousMonitor || (monitor != nil && next.mode != previous.mode) {
            monitorPresentationRevision &+= 1
        }
        if next.displayedActivity?.id != previous.displayedActivity?.id
            || next.isConcealed != previous.isConcealed {
            hoverRevision &+= 1
        }
        let current = snapshot
        guard current != previous else { return }
        for continuation in continuations.values {
            continuation.yield(current)
        }
    }

    private func visibleMonitor(in snapshot: IslandSnapshot) -> IslandActivity? {
        guard snapshot.mode != .hidden, !snapshot.isConcealed,
              snapshot.displayedActivity?.kind == .monitor else { return nil }
        return snapshot.displayedActivity
    }

    private func removeSubscriber(_ subscriberID: Int) {
        continuations[subscriberID] = nil
    }
}
