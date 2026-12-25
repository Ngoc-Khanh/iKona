/// A hit-region sample and whether it came from actual pointer movement rather than a layout update.
public struct IslandPointerUpdate: Sendable, Equatable {
    public let region: IslandHoverRegion?
    public let isFromMovement: Bool
    /// An expanded resize moved the hit region, not the pointer. Motion outside may still collapse it.
    public let waitsForMovementToCollapse: Bool

    public init(region: IslandHoverRegion?, isFromMovement: Bool, waitsForMovementToCollapse: Bool = false) {
        self.region = region
        self.isFromMovement = isFromMovement
        self.waitsForMovementToCollapse = waitsForMovementToCollapse
    }
}
