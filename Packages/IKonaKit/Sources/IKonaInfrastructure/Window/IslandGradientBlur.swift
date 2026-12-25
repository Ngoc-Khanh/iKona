import AppKit

/// The Default backdrop's gradient blur. macOS has no public blur whose strength fades, so this puts Core
/// Animation's private `variableBlur` filter, looked up at run time, on the system effect view's own
/// backdrop layer. Where the filter or that layer is gone, the view keeps its masked material.
enum IslandGradientBlur {
    private static let radius = 2.0

    /// The filter, blurring by `feather`'s alpha, or nil when the system no longer offers it.
    static func makeFilter(feather: CGImage) -> NSObject? {
        let selector = NSSelectorFromString("filterWithType:")
        guard let filterClass = NSClassFromString("CAFilter") as AnyObject?, filterClass.responds(to: selector),
              let filter = filterClass.perform(selector, with: "variableBlur")?.takeUnretainedValue() as? NSObject
        else { return nil }
        filter.setValue(radius, forKey: "inputRadius")
        filter.setValue(feather, forKey: "inputMaskImage")
        filter.setValue(true, forKey: "inputNormalizeEdges")
        return filter
    }

    /// Puts `filter` on the backdrop layer under `root` and hides the material's tints beside it.
    /// Returns false, changing nothing, when there is no backdrop layer.
    static func apply(_ filter: Any, under root: CALayer) -> Bool {
        var applied = false
        let sublayers = root.sublayers ?? []
        if let backdrop = sublayers.first(where: isBackdrop) {
            backdrop.filters = [filter]
            // The system samples at a fraction of the size, which would soften the area left sharp.
            backdrop.setValue(1.0, forKey: "scale")
            sublayers.filter { $0 !== backdrop }.forEach { $0.opacity = 0 }
            applied = true
        }
        for layer in sublayers where !isBackdrop(layer) {
            applied = apply(filter, under: layer) || applied
        }
        return applied
    }

    private static func isBackdrop(_ layer: CALayer) -> Bool {
        NSStringFromClass(type(of: layer)) == "CABackdropLayer"
    }
}

/// The system effect view behind the expanded body, drawing the gradient blur. It adds no shade: the
/// island's drop shadow already darkens the same area. It never takes a click.
final class IslandBackdropEffectView: NSVisualEffectView {
    private var feather: CGImage?
    private var filter: NSObject?

    /// Sets the alpha image the blur's strength follows.
    func setFeather(_ image: CGImage) {
        feather = image
        filter = IslandGradientBlur.makeFilter(feather: image)
        maskImage = filter == nil ? NSImage(cgImage: image, size: bounds.size) : nil
        needsDisplay = true
    }

    override func updateLayer() {
        super.updateLayer()
        guard let layer, let feather, let filter else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        // Without a backdrop layer to filter, fade the whole material instead.
        if !IslandGradientBlur.apply(filter, under: layer), maskImage == nil {
            maskImage = NSImage(cgImage: feather, size: bounds.size)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
