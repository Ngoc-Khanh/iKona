import IKonaDomain

/// The island's current state, shared by the Island use cases.
///
/// Applies `IslandArbiter` to every change and publishes an `IslandSnapshot` to each subscriber when
/// the snapshot changes.
public actor IslandStateStore {
    private let arbiter: IslandArbiter
    private var state = IslandState.initial
    private var isPointerInside = false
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
        update(arbiter.present(activity, in: state))
        // An expired activity preempted by another is no longer under the pointer.
        if let deferredDismissal, snapshot.displayedActivity?.id != deferredDismissal {
            dismiss(activityID: deferredDismissal)
        }
    }

    public func dismiss(activityID: IslandActivity.ID, waitsForPointerExit: Bool = false) {
        if waitsForPointerExit, isPointerInside, snapshot.displayedActivity?.id == activityID {
            deferredDismissal = activityID
            return
        }
        if deferredDismissal == activityID { deferredDismissal = nil }
        update(arbiter.dismiss(activityID: activityID, in: state))
    }

    func setPointerInside(_ inside: Bool) {
        guard inside != isPointerInside else { return }
        let previous = snapshot
        isPointerInside = inside
        if !inside, let deferredDismissal {
            self.deferredDismissal = nil
            state = arbiter.dismiss(activityID: deferredDismissal, in: state)
        }
        publishChange(from: previous)
    }

    public func expand(trigger: IslandExpansionTrigger) {
        update(arbiter.expand(state, trigger: trigger))
    }

    public func collapse() {
        update(arbiter.collapse(state))
    }

    private var snapshot: IslandSnapshot {
        IslandSnapshot(mode: state.mode, displayedActivity: arbiter.displayedActivity(in: state), isPointerInside: isPointerInside)
    }

    private func update(_ newState: IslandState) {
        let previous = snapshot
        state = newState
        publishChange(from: previous)
    }

    private func publishChange(from previous: IslandSnapshot) {
        let current = snapshot
        guard current != previous else { return }
        for continuation in continuations.values {
            continuation.yield(current)
        }
    }

    private func removeSubscriber(_ subscriberID: Int) {
        continuations[subscriberID] = nil
    }
}
