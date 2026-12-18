import IKonaDomain

public struct DismissIslandActivityCommand: Sendable, Equatable {
    public let activityID: IslandActivity.ID

    /// Automatic expiry must not remove content the pointer is still inspecting.
    public let waitsForPointerExit: Bool

    public init(activityID: IslandActivity.ID, waitsForPointerExit: Bool = false) {
        self.waitsForPointerExit = waitsForPointerExit
        self.activityID = activityID
    }
}

/// Removes an activity from the island. An unknown id changes nothing.
public protocol DismissIslandActivityUseCase: UseCase<DismissIslandActivityCommand, Void> {}
