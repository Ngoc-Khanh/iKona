import IKonaDomain

public struct ExpandIslandCommand: Sendable, Equatable {
    public let trigger: IslandExpansionTrigger
    /// The pointer event that scheduled a delayed hover preview.
    public let expectedHoverRevision: UInt64?
    /// The activity that supplied a click action, if it was bound to one.
    public let expectedActivityID: IslandActivity.ID?

    public init(
        trigger: IslandExpansionTrigger,
        expectedHoverRevision: UInt64? = nil,
        expectedActivityID: IslandActivity.ID? = nil
    ) {
        self.trigger = trigger
        self.expectedHoverRevision = expectedHoverRevision
        self.expectedActivityID = expectedActivityID
    }
}

/// Hover previews the displayed activity, or home content when there is none; a click opens the island
/// and pins the displayed activity if it opted in.
public protocol ExpandIslandUseCase: UseCase<ExpandIslandCommand, Void> {}
