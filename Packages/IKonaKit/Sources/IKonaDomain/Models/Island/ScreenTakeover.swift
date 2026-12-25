/// Something on the island's screen that the island makes way for.
public struct ScreenTakeover: Sendable, Equatable {
    /// Mission Control is open.
    public let isMissionControlOpen: Bool
    /// An app fills the island's screen in its own full-screen Space, not split with another app.
    public let isFullScreenAppShown: Bool

    public init(isMissionControlOpen: Bool, isFullScreenAppShown: Bool) {
        self.isMissionControlOpen = isMissionControlOpen
        self.isFullScreenAppShown = isFullScreenAppShown
    }

    /// Whether the island should be concealed.
    public var isActive: Bool { isMissionControlOpen || isFullScreenAppShown }

    public static let none = ScreenTakeover(isMissionControlOpen: false, isFullScreenAppShown: false)
}
