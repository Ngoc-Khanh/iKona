import IKonaDomain

public struct PresentIslandActivityCommand: Sendable, Equatable {
    public let activity: IslandActivity

    public init(activity: IslandActivity) {
        self.activity = activity
    }
}

/// Shows an activity on the island, or updates the one with the same id. Other features call this.
public protocol PresentIslandActivityUseCase: UseCase<PresentIslandActivityCommand, Void> {}
