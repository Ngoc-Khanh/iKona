import AppKit
import SwiftUI

/// A stroked capsule that plays one cycle over and over, as a Core Animation layer. The render server
/// plays it, so iKona does no work while it pulses.
struct PulsingRing: NSViewRepresentable {
    /// One cycle: the ring's size and opacity at shares of it, played linearly between them.
    nonisolated struct Cycle: Equatable {
        var duration: Duration
        var keyTimes: [Double]
        var sizes: [CGSize]
        var opacities: [Double]
    }

    let cycle: Cycle
    let tint: Color
    let lineWidth: CGFloat
    /// Where the ring is centred, from the leading edge; it is centred vertically.
    let centerX: CGFloat

    func makeNSView(context: Context) -> PulsingRingView {
        PulsingRingView()
    }

    func updateNSView(_ view: PulsingRingView, context: Context) {
        view.show(PulsingRingView.Look(
            cycle: cycle,
            color: tint.resolve(in: context.environment).cgColor,
            lineWidth: lineWidth,
            centerX: centerX
        ))
    }

    static func dismantleNSView(_ view: PulsingRingView, coordinator: Void) {
        view.stop()
    }
}

/// Draws one `Look`; a new cycle starts over, anything else changes under the running one.
final class PulsingRingView: NSView {
    struct Look: Equatable {
        let cycle: PulsingRing.Cycle
        let color: CGColor
        let lineWidth: CGFloat
        let centerX: CGFloat
    }

    private static let pulseKey = "pulse"

    private let ring = CALayer()
    private var look: Look?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        // Nothing shows unless the cycle is playing.
        ring.opacity = 0
        layer?.addSublayer(ring)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Clicks and the pointer belong to the views behind the ring.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Core Animation drops a layer's animations while it is out of a window.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stop() } else { start() }
    }

    override func layout() {
        super.layout()
        place()
    }

    func show(_ look: Look) {
        // SwiftUI updates more often than the look changes; reapplying would restart the cycle.
        guard look != self.look else { return }
        let restarts = look.cycle != self.look?.cycle
        self.look = look
        place()
        if restarts { start() }
    }

    func stop() {
        ring.removeAnimation(forKey: Self.pulseKey)
    }

    private func place() {
        guard let look, let layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ring.borderColor = look.color
        ring.borderWidth = look.lineWidth
        ring.position = CGPoint(x: look.centerX, y: layer.bounds.midY)
        CATransaction.commit()
    }

    private func start() {
        guard let look, window != nil else { return }
        let cycle = look.cycle
        let size = CAKeyframeAnimation(keyPath: "bounds.size")
        size.values = cycle.sizes.map { NSValue(size: $0) }
        // Half the shorter side at every moment keeps the ring a capsule.
        let corner = CAKeyframeAnimation(keyPath: "cornerRadius")
        corner.values = cycle.sizes.map { min($0.width, $0.height) / 2 }
        let opacity = CAKeyframeAnimation(keyPath: "opacity")
        opacity.values = cycle.opacities
        let duration = cycle.duration / .seconds(1)
        for animation in [size, corner, opacity] {
            animation.keyTimes = cycle.keyTimes.map { NSNumber(value: $0) }
            animation.duration = duration
        }
        let pulse = CAAnimationGroup()
        pulse.animations = [size, corner, opacity]
        pulse.duration = duration
        pulse.repeatCount = .infinity
        pulse.isRemovedOnCompletion = false
        pulse.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 30)
        ring.add(pulse, forKey: Self.pulseKey)
    }
}

#if DEBUG
#Preview("Pulsing ring") {
    PulsingRing(
        cycle: PulsingRing.Cycle(duration: .seconds(2), keyTimes: [0, 0.6, 1],
                                 sizes: [CGSize(width: 13, height: 20), CGSize(width: 31, height: 31),
                                         CGSize(width: 31, height: 31)],
                                 opacities: [1, 0, 0]),
        tint: .red, lineWidth: 1.5, centerX: 34
    )
    .frame(width: 68, height: 46)
    .padding()
    .background(.black)
}
#endif
