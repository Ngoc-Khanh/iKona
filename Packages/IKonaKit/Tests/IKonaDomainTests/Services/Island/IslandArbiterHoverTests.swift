import Foundation
import IKonaDomain
import Testing

@Suite("IslandArbiter, opening on hover")
struct IslandArbiterHoverTests {
    private let arbiter = IslandArbiter()

    private func activity(
        kind: IslandActivityKind = "test", priority: ActivityPriority = .normal, alertStyle: IslandAlertStyle? = nil
    ) -> IslandActivity {
        IslandActivity(id: "a", kind: kind, priority: priority, startedAt: Date(timeIntervalSinceReferenceDate: 0),
                       alertStyle: alertStyle)
    }

    @Test("hovering a compact island previews its activity, and leaving closes it again", arguments: [
        ActivityPriority.background, .low, .normal, .high,
    ])
    func hoverPreviews(priority: ActivityPriority) {
        let compact = IslandState(mode: .compact, activities: [activity(priority: priority)])

        let preview = arbiter.expand(compact, trigger: .hover)

        #expect(preview == IslandState(mode: .expanded, activities: compact.activities))
        #expect(arbiter.collapse(preview) == compact)
    }

    @Test("hovering a compact alert opens it, and leaving closes it again")
    func hoverOpensCompactAlert() {
        let compact = arbiter.present(activity(priority: .high, alertStyle: .compact), in: .initial)

        let preview = arbiter.expand(compact, trigger: .hover)

        #expect(preview.mode == .expanded)
        #expect(arbiter.collapse(preview).mode == .compact)
    }

    @Test("hovering never opens the lock")
    func hoverKeepsLock() {
        let locked = IslandState(mode: .compact, activities: [activity(kind: .lockScreen, priority: .critical)])

        #expect(arbiter.expand(locked, trigger: .hover) == locked)
    }
}
