import CoreGraphics

/// The parts of an `NSScreen` the island geometry needs, as plain values.
public nonisolated struct ScreenDescriptor: Sendable, Equatable {
    /// `ConnectedDisplay.id` of the display, or `nil` when the system does not give one.
    public let displayID: String?
    /// Frame in AppKit screen coordinates (origin bottom-left).
    public let frame: CGRect
    /// Whether this is the primary screen (the one with the menu bar).
    public let isMain: Bool
    /// Size of the camera housing, or `nil` when the screen has no notch.
    public let notchSize: CGSize?

    public init(displayID: String? = nil, frame: CGRect, isMain: Bool, notchSize: CGSize?) {
        self.displayID = displayID
        self.frame = frame
        self.isMain = isMain
        self.notchSize = notchSize
    }
}
