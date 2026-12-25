import IKonaDomain

/// A single island shows every activity itself.
extension IslandStateStore: IslandActivityRouter {
    public func snapshots(showing kind: IslandActivityKind) -> AsyncStream<IslandSnapshot> { snapshots() }
}
