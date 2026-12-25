import IKonaDomain

/// Where features' activities go: the state of the one island, or something that spreads them over several.
public protocol IslandActivityRouter: Sendable {
    func present(_ activity: IslandActivity) async
    func dismiss(activityID: IslandActivity.ID, waitsForPointerExit: Bool) async
    /// Closes every alert at once, even one the pointer is holding.
    func dismissAlerts() async
    /// The state of the island that shows activities of `kind`: the current snapshot, then every change.
    func snapshots(showing kind: IslandActivityKind) async -> AsyncStream<IslandSnapshot>
}
