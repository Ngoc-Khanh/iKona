import Foundation
import IKonaDomain

/// Values shared by the Island use case tests.
enum IslandFixtures {
    static let start = Date(timeIntervalSinceReferenceDate: 0)

    static func activity(_ id: String, priority: ActivityPriority = .normal) -> IslandActivity {
        IslandActivity(id: id, kind: "test", priority: priority, startedAt: start)
    }
}
