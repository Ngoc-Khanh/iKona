import Foundation
import IKonaDomain

/// Values shared by the Island use case tests.
public enum IslandFixtures {
    public static let start = Date(timeIntervalSinceReferenceDate: 0)
    public static let monitor = IslandActivity(
        id: "monitor", kind: .monitor, priority: .normal, startedAt: start, prefersInteractivePreview: true
    )

    public static func activity(_ id: String, priority: ActivityPriority = .normal) -> IslandActivity {
        IslandActivity(id: id, kind: "test", priority: priority, startedAt: start)
    }
}
