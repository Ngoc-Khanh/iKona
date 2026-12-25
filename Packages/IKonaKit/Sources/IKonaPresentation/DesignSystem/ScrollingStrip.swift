import AppKit
import SwiftUI

/// An image that glides sideways in a loop behind faded edges, as a Core Animation layer. The render
/// server plays the glide, so iKona does no work while it moves: the same line moved by SwiftUI updated
/// the island on every frame.
struct ScrollingStrip: NSViewRepresentable {
    /// One lap of the loop: the strip's horizontal offsets at shares of the lap, played linearly between
    /// them and repeated from `startDate`.
    nonisolated struct Glide: Equatable {
        var startDate: Date
        var lap: Duration
        var keyTimes: [Double]
        var offsets: [CGFloat]
    }

    let image: CGImage
    let scale: CGFloat
    /// Where the strip starts, from the leading edge.
    let leadingInset: CGFloat
    /// The share of the width that fades at each edge.
    let fadeFraction: CGFloat
    let glide: Glide

    func makeNSView(context: Context) -> ScrollingStripView {
        ScrollingStripView()
    }

    func updateNSView(_ view: ScrollingStripView, context: Context) {
        view.show(ScrollingStripView.Look(
            image: image,
            scale: scale,
            leadingInset: leadingInset,
            fadeFraction: fadeFraction,
            glide: glide
        ))
    }
}

/// Draws one `Look`; a new image or glide restarts the loop at the glide's own time.
final class ScrollingStripView: NSView {
    struct Look: Equatable {
        let image: CGImage
        let scale: CGFloat
        let leadingInset: CGFloat
        let fadeFraction: CGFloat
        let glide: ScrollingStrip.Glide
    }

    private static let glideKey = "glide"

    private let strip = CALayer()
    private let fade = CAGradientLayer()
    private var look: Look?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        strip.anchorPoint = .zero
        fade.startPoint = CGPoint(x: 0, y: 0.5)
        fade.endPoint = CGPoint(x: 1, y: 0.5)
        fade.colors = [CGColor.clear, CGColor.black, CGColor.black, CGColor.clear]
        layer?.addSublayer(strip)
        layer?.mask = fade
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Clicks and the pointer belong to the views behind the strip.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Core Animation drops a layer's animations while it is out of a window.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { startGlide() }
    }

    override func layout() {
        super.layout()
        place()
    }

    func show(_ look: Look) {
        // SwiftUI updates more often than the look changes; reapplying would restart the loop.
        guard look != self.look else { return }
        let restarts = look.image !== self.look?.image || look.glide != self.look?.glide
        self.look = look
        place()
        if restarts { startGlide() }
    }

    private func place() {
        guard let look, let layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fade.frame = layer.bounds
        fade.locations = [0, look.fadeFraction, 1 - look.fadeFraction, 1].map { NSNumber(value: Double($0)) }
        let size = CGSize(width: CGFloat(look.image.width) / look.scale, height: CGFloat(look.image.height) / look.scale)
        strip.contents = look.image
        strip.contentsScale = look.scale
        strip.frame = CGRect(
            x: look.leadingInset,
            y: ((layer.bounds.height - size.height) / 2).rounded(),
            width: size.width,
            height: size.height
        )
        CATransaction.commit()
    }

    private func startGlide() {
        guard let look, window != nil else { return }
        let glide = look.glide
        let lap = glide.lap / .seconds(1)
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
        animation.values = glide.offsets
        animation.keyTimes = glide.keyTimes.map { NSNumber(value: $0) }
        animation.duration = lap
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        // Already this far into the loop, so lines started together stay in step.
        let elapsed = max(0, Date.now.timeIntervalSince(glide.startDate))
        animation.beginTime = strip.convertTime(CACurrentMediaTime(), from: nil) - elapsed
        strip.add(animation, forKey: Self.glideKey)
    }
}
