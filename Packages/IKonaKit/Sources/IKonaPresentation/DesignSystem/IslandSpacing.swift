import CoreGraphics

enum IslandSpacing {
    static let compactInset: CGFloat = 7
    static let compactTopCornerRadius: CGFloat = 6
    static let compactBottomCornerRadius: CGFloat = 10
    static let monitorNotchClearance: CGFloat = 4.5
    /// Compact content that hugs the notch stays this far from it.
    static let notchInset: CGFloat = 5
    /// Without a notch each side ends this far from the middle: a 24 pt gap between the two.
    static let pillInnerInset: CGFloat = 12
}
