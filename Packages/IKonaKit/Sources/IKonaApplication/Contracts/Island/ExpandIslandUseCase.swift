import IKonaDomain

public struct ExpandIslandCommand: Sendable, Equatable {
    public let trigger: IslandExpansionTrigger

    public init(trigger: IslandExpansionTrigger) {
        self.trigger = trigger
    }
}

/// Expands the island, following the rule for `trigger`: hovering opens only an island without
/// activities, a click opens any island.
public protocol ExpandIslandUseCase: UseCase<ExpandIslandCommand, Void> {}
