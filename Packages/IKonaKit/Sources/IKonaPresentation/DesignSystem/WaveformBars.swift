import AppKit
import SwiftUI

/// The waveform's bars as Core Animation layers. The render server plays their motion, so iKona does no
/// work while they dance: the same bars animated by SwiftUI updated the whole island on every frame.
struct WaveformBars: NSViewRepresentable {
    enum Motion {
        /// Following `WaveformMotion`'s loop.
        case dancing
        /// Still, at a middle height.
        case resting
        /// Collapsed to dots.
        case dots
    }

    let motion: Motion
    let tint: Color
    let barCount: Int
    let barWidth: CGFloat
    let barSpacing: CGFloat
    let height: CGFloat

    func makeNSView(context: Context) -> WaveformLayerView {
        WaveformLayerView()
    }

    func updateNSView(_ view: WaveformLayerView, context: Context) {
        view.show(WaveformLayerView.Look(
            motion: motion,
            color: tint.resolve(in: context.environment).cgColor,
            barCount: barCount,
            barWidth: barWidth,
            barSpacing: barSpacing,
            height: height
        ))
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: WaveformLayerView, context: Context) -> CGSize? {
        CGSize(width: CGFloat(barCount) * (barWidth + barSpacing) - barSpacing, height: height)
    }
}

/// Draws one `Look`, springing to a new one from wherever the bars are.
final class WaveformLayerView: NSView {
    struct Look: Equatable {
        let motion: WaveformBars.Motion
        let color: CGColor
        let barCount: Int
        let barWidth: CGFloat
        let barSpacing: CGFloat
        let height: CGFloat
    }

    private static let heightKey = "bounds.size.height"
    private static let colorKey = "backgroundColor"
    private static let restingShare: CGFloat = 0.45

    private var look: Look?
    private var bars: [CALayer] = []

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Clicks and the pointer belong to the island behind the bars.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Core Animation drops a layer's animations while it is out of a window.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { apply(animated: false) }
    }

    func show(_ look: Look) {
        // SwiftUI updates more often than the look changes; reapplying would restart the loop.
        guard look != self.look else { return }
        let isFirst = self.look == nil
        self.look = look
        if bars.count != look.barCount { makeBars(count: look.barCount) }
        apply(animated: !isFirst)
    }

    private func makeBars(count: Int) {
        bars.forEach { $0.removeFromSuperlayer() }
        bars = (0..<count).map { _ in CALayer() }
        bars.forEach { layer?.addSublayer($0) }
    }

    private func apply(animated: Bool) {
        guard let look else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (index, bar) in bars.enumerated() {
            let shown = bar.presentation() ?? bar
            let oldHeight = shown.bounds.height
            let oldColor = shown.backgroundColor
            let heights = heights(bar: index, of: look)
            bar.removeAllAnimations()
            bar.backgroundColor = look.color
            bar.cornerRadius = look.barWidth / 2
            bar.bounds = CGRect(x: 0, y: 0, width: look.barWidth, height: heights[0])
            bar.position = CGPoint(
                x: CGFloat(index) * (look.barWidth + look.barSpacing) + look.barWidth / 2,
                y: look.height / 2
            )
            if heights.count > 1 { bar.add(loop(through: heights), forKey: "loop") }
            guard animated else { continue }
            // Added on top of the loop, so dancing also starts from where the bar is.
            let settle = spring(keyPath: Self.heightKey)
            settle.isAdditive = true
            settle.fromValue = oldHeight - heights[0]
            settle.toValue = 0
            bar.add(settle, forKey: "settle")
            let recolor = spring(keyPath: Self.colorKey)
            recolor.fromValue = oldColor
            recolor.toValue = look.color
            bar.add(recolor, forKey: "recolor")
        }
        CATransaction.commit()
    }

    /// The heights the bar goes through: a closed loop while dancing, otherwise the one it holds.
    private func heights(bar: Int, of look: Look) -> [CGFloat] {
        switch look.motion {
        case .dots: return [look.barWidth]
        case .resting: return [look.height * Self.restingShare]
        case .dancing:
            let range = look.height - look.barWidth
            let heights = WaveformMotion.levels(bar: bar).map { look.barWidth + range * CGFloat($0) }
            return heights + heights.prefix(1)
        }
    }

    private func loop(through heights: [CGFloat]) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: Self.heightKey)
        animation.values = heights
        animation.duration = WaveformMotion.duration
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        return animation
    }

    private func spring(keyPath: String) -> CASpringAnimation {
        let animation = CASpringAnimation(
            perceptualDuration: WaveformMotion.springDuration,
            bounce: CGFloat(WaveformMotion.springBounce)
        )
        animation.keyPath = keyPath
        animation.duration = animation.settlingDuration
        return animation
    }
}
