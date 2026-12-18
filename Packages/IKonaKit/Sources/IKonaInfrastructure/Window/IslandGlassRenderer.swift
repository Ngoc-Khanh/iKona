import AppKit
import IKonaDomain

/// Draws the island body for an appearance other than Default. Without one, every appearance falls back
/// to the blurred Default backdrop; the Composition Root injects one when the build can draw glass.
@MainActor
public protocol IslandGlassRenderer: AnyObject {
    /// Whether this renderer can draw `appearance`.
    func supports(_ appearance: IslandAppearance) -> Bool
    /// A new view that draws `appearance` with the given top corner radius.
    func makeGlassView(for appearance: IslandAppearance, cornerRadius: CGFloat) -> NSView
    /// Updates a view made by `makeGlassView` for the body's current height. Cheap when nothing changed.
    func update(_ view: NSView, for appearance: IslandAppearance, bodyHeight: CGFloat)
}
