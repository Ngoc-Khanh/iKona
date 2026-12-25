import AppKit
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("PulsingRing")
struct PulsingRingTests {
    @Test("plays only while in a window, and takes no clicks")
    func playsInWindow() {
        let view = PulsingRingView(frame: NSRect(x: 0, y: 0, width: 68, height: 46))
        view.show(PulsingRingView.Look(cycle: BatteryPulse.cycle, color: .white, lineWidth: 1.5, centerX: 20))
        let ring = view.layer?.sublayers?.first
        #expect(ring?.animationKeys() == nil)

        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(view)
        #expect(ring?.animationKeys() == ["pulse"])
        #expect(view.hitTest(NSPoint(x: 20, y: 23)) == nil)

        view.removeFromSuperview()
        #expect(ring?.animationKeys() == nil)
    }
}
