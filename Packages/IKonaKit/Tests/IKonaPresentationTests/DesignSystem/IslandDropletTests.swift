import SwiftUI
import Testing
@testable import IKonaPresentation

@MainActor
@Suite("IslandDroplet")
struct IslandDropletTests {
    @Test("the badge settles into a 36 pt circle on the centre line", arguments: [HorizontalEdge.leading, .trailing])
    func circularBadge(edge: HorizontalEdge) throws {
        let opening = timeline(showing: true)
        #expect(abs(opening.duration - 0.54) < 0.001)
        let settled = opening.value(time: opening.duration)
        #expect(settled == .detached)
        #expect(try alpha(at: CGPoint(x: 28, y: 17), in: settled, edge: edge) > 128)
        #expect(try alpha(at: CGPoint(x: 28, y: 19), in: settled, edge: edge) == 0)
        #expect(try alpha(at: CGPoint(x: 28, y: -17), in: settled, edge: edge) > 128)
        #expect(try alpha(at: CGPoint(x: 44, y: 0), in: settled, edge: edge) > 200)
        #expect(try alpha(at: CGPoint(x: 47, y: 0), in: settled, edge: edge) == 0)
    }

    @Test("a ⏮/⏭ press holds the settled badge still for about 1.5 s before it goes back in")
    func holdsSettledBadge() {
        let shown = MusicMediaKeyViewModel.feedbackDuration / .seconds(1)
        #expect(abs(shown - timeline(showing: true).duration - 1.5) < 0.01)
    }

    @Test("the sticky thread snaps after the crest, leaving the badge apart at rest", arguments: [HorizontalEdge.leading, .trailing])
    func threadSnaps(edge: HorizontalEdge) throws {
        let opening = timeline(showing: true)
        for frame in [opening.value(time: 0.34), opening.value(time: 0.54), IslandDroplet.detached] {
            #expect(try alpha(at: CGPoint(x: middle(of: frame), y: 0), in: frame, edge: edge) == 0)
        }
    }

    @Test("the badge pops out fast, stretches its neck to a thread past its resting place, then springs back", arguments: [HorizontalEdge.leading, .trailing])
    func popsAndSpringsBack(edge: HorizontalEdge) throws {
        let opening = timeline(showing: true)
        let popping = opening.value(time: 0.12)
        #expect(popping.center > 8)
        #expect(try alpha(at: CGPoint(x: 2, y: 0), in: popping, edge: edge) > 200)

        let crest = opening.value(time: 0.25)
        #expect(crest.center >= IslandDroplet.detached.center + 4)
        #expect(crest.symbolOpacity > 0.9)
        #expect(try thread(in: crest, edge: edge))

        var previous = crest.center
        for step in 26...54 {
            let center = opening.value(time: Double(step) / 100).center
            #expect(center <= previous + 0.001)
            previous = center
        }
    }

    @Test("the badge gathers apart, sticks to the side again, then slides straight in", arguments: [HorizontalEdge.leading, .trailing])
    func gathersThenSlidesIn(edge: HorizontalEdge) throws {
        let closing = timeline(showing: false)
        #expect(abs(closing.duration - 0.46) < 0.001)
        let gathering = closing.value(time: 0.12)
        #expect(gathering.center > 18.5)
        #expect(gathering.radius < IslandDroplet.detached.radius - 0.5)
        #expect((0.6..<1).contains(gathering.symbolOpacity))
        #expect(try alpha(at: CGPoint(x: middle(of: gathering), y: 0), in: gathering, edge: edge) == 0)

        let joined = closing.value(time: 0.28)
        #expect(joined.center > 12)
        #expect(try alpha(at: CGPoint(x: 2, y: 0), in: joined, edge: edge) > 200)
        #expect(try alpha(at: CGPoint(x: 2, y: 9), in: joined, edge: edge) > 128)

        #expect(closing.value(time: 0.37).center < 0)
        #expect(try alpha(at: CGPoint(x: 8, y: 0), in: closing.value(time: 0.40), edge: edge) == 0)

        let end = closing.value(time: closing.duration)
        #expect(end.maskOpacity == 0)
        #expect(try alpha(at: CGPoint(x: -16, y: 0), in: end, edge: edge) == 0)
    }

    @Test("the sliding badge stays a level circle and only shrinks", arguments: [HorizontalEdge.leading, .trailing])
    func staysLevel(edge: HorizontalEdge) throws {
        let closing = timeline(showing: false)
        var previousRadius = closing.value(time: 0.28).radius
        for step in 29...46 {
            let radius = closing.value(time: Double(step) / 100).radius
            #expect(radius <= previousRadius + 0.001)
            previousRadius = radius
        }
        for time in [0.12, 0.28] {
            let frame = closing.value(time: time)
            let center = frame.center * IslandDroplet.maskScale
            let radius = frame.radius * IslandDroplet.maskScale
            for side: CGFloat in [-1, 1] {
                #expect(try alpha(at: CGPoint(x: center, y: side * (radius - 2.5)), in: frame, edge: edge) > 128)
                #expect(try alpha(at: CGPoint(x: center, y: side * (radius + 2.5)), in: frame, edge: edge) == 0)
            }
        }
    }

    @Test("both directions keep moving smoothly through each phase change", arguments: [true, false])
    func blendsPhases(showing: Bool) {
        let motion = timeline(showing: showing)
        for time in showing ? [0.07, 0.19] : [0.15, 0.28] {
            let before = motion.value(time: time - 0.001).center
            let join = motion.value(time: time).center
            let after = motion.value(time: time + 0.001).center
            let incoming = join - before
            let outgoing = after - join
            #expect(abs(incoming) > 0.005)
            #expect(abs(outgoing - incoming) <= 0.25 * max(abs(incoming), abs(outgoing)))
        }
    }

    @Test("an interrupted motion turns around from where the badge is", arguments: [true, false])
    func turnsAroundInPlace(showing: Bool) {
        let interrupted = timeline(showing: !showing).value(time: 0.2)
        let motion = KeyframeTimeline(initialValue: interrupted) {
            IslandDroplet.keyframes(from: interrupted, showing: showing)
        }
        #expect(motion.value(time: 0) == interrupted)
        #expect(abs(motion.value(time: 0.01).center - interrupted.center) < 1)
        let end = motion.value(time: motion.duration).center
        #expect(showing ? end == 20 : end < 0)
    }

    /// Whether the badge hangs on a thread: joined at the middle of the gap, but under 6 mask points thick there.
    private func thread(in frame: IslandDroplet, edge: HorizontalEdge) throws -> Bool {
        let middle = middle(of: frame)
        return try alpha(at: CGPoint(x: middle, y: 0), in: frame, edge: edge) > 128
            && alpha(at: CGPoint(x: middle, y: 3), in: frame, edge: edge) < 128
            && alpha(at: CGPoint(x: middle, y: -3), in: frame, edge: edge) < 128
    }

    @Test("a slower pace stretches the motion without changing its shape", arguments: [true, false])
    func slowerPace(showing: Bool) {
        let initial: IslandDroplet = showing ? .hidden : .detached
        let pace = 1.6
        let reference = timeline(showing: showing)
        let slow = KeyframeTimeline(initialValue: initial) {
            IslandDroplet.keyframes(from: initial, showing: showing, pace: pace)
        }
        #expect(abs(slow.duration - reference.duration * pace) < 0.001)
        for step in 0...20 {
            let time = reference.duration * Double(step) / 20
            let expected = reference.value(time: time)
            let actual = slow.value(time: time * pace)
            #expect(abs(actual.center - expected.center) < 0.01)
            #expect(abs(actual.radius - expected.radius) < 0.01)
            #expect(abs(actual.neck - expected.neck) < 0.01)
            #expect(abs(actual.symbolOpacity - expected.symbolOpacity) < 0.01)
        }
    }

    @Test("CPU launches inside settled RAM and ends one badge and gap farther left")
    func chainEntry() {
        let motion = IslandDropletChainMotion(from: .hidden, showing: true, pace: 1)
        for step in 0..<54 {
            #expect(motion.frame(at: Double(step) / 100).cpu.maskOpacity == 0)
        }
        let launch = motion.frame(at: 0.54)
        let islandLeadingX: CGFloat = 100
        let ramX = islandLeadingX + launch.ramX
        let cpuX = islandLeadingX + launch.cpuX
        #expect(launch.ram == .detached)
        #expect(abs(ramX - cpuX) < 18)
        #expect(motion.frame(at: 0.55).cpu.maskOpacity > 0)
        let settled = motion.frame(at: 1.08)
        #expect(settled.cpuX < settled.ramX && settled.ramX < 0)
        #expect(abs(settled.ramX - settled.cpuX - 46.23) < 0.01)
        #expect(settled == IslandDropletChainFrame.resting(shown: true))
        #expect(IslandDropletChainFrame.resting(shown: false) == .hidden)
    }

    @Test("only CPU exits first and both disappear at the departure cap")
    func chainDeparture() {
        let start = IslandDropletChainFrame.resting(shown: true)
        let normal = IslandDropletChainMotion(from: start, showing: false, pace: 1)
        #expect(normal.frame(at: 0.3).ram == .detached)
        #expect(normal.frame(at: 0.3).cpu != .detached)
        #expect(normal.frame(at: 0.48).ram != .detached)
        #expect(normal.frame(at: 0.92) == .hidden)
        let slow = IslandDropletChainMotion(from: start, showing: false, pace: 2)
        #expect(slow.frame(at: 1.499) != .hidden)
        #expect(slow.frame(at: 1.5) == .hidden)
    }

    @Test("opening and closing interruptions resume both rendered poses in place")
    func chainInterruptions() {
        let opening = IslandDropletChainMotion(from: .hidden, showing: true, pace: 1)
        for time in [0.2, 0.74] {
            let interrupted = opening.frame(at: time)
            let closing = IslandDropletChainMotion(from: interrupted, showing: false, pace: 1)
            #expect(closing.frame(at: 0) == interrupted)
            let returning = closing.frame(at: 0.1)
            let resumed = IslandDropletChainMotion(from: returning, showing: true, pace: 1)
            #expect(resumed.frame(at: 0) == returning)
            #expect(resumed.frame(at: resumed.duration) == .resting(shown: true))
        }
    }

    @Test("a retracting chain is done the moment RAM is behind the body, not after its unseen fade")
    func chainEndsWhenHidden() {
        let shown = IslandDropletChainFrame.resting(shown: true)
        let motion = IslandDropletChainMotion(from: shown, showing: false, pace: 1)
        #expect(abs(motion.duration - 0.86) < 0.001)
        let last = motion.frame(at: motion.duration - 0.001).ram
        #expect(last.center + last.radius < 0)
        #expect(motion.frame(at: motion.duration) == .hidden)
    }

    @Test("the reduced-motion pose stays present until fade completion and ignores an interrupted fade")
    func reducedMotionDeparture() {
        var fade = IslandDropletFade()
        _ = fade.update(showing: true)
        let leaving = fade.update(showing: false)
        #expect(!fade.isVisible && fade.isPresent)
        _ = fade.update(showing: true)
        fade.finish(leaving)
        #expect(fade.isVisible && fade.isPresent)
        let final = fade.update(showing: false)
        fade.finish(final)
        #expect(!fade.isPresent)
    }

    /// The middle of the gap between the edge and the badge, in mask points.
    private func middle(of frame: IslandDroplet) -> CGFloat {
        ((frame.center - frame.radius) * IslandDroplet.maskScale / 2).rounded()
    }

    private func timeline(showing: Bool) -> KeyframeTimeline<IslandDroplet> {
        let initial: IslandDroplet = showing ? .hidden : .detached
        return KeyframeTimeline(initialValue: initial) {
            IslandDroplet.keyframes(from: initial, showing: showing)
        }
    }

    private func alpha(
        at point: CGPoint, in frame: IslandDroplet, edge: HorizontalEdge = .trailing
    ) throws -> UInt8 {
        let mask = IslandDropletMask(edge: edge, droplet: frame) { EmptyView() }
        let image = try #require(ImageRenderer(content: mask).cgImage)
        let x = image.width / 2 + Int(point.x) * (edge == .trailing ? 1 : -1)
        let y = image.height / 2 + Int(point.y)
        let buffer = try #require(CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ))
        buffer.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let pixels = try #require(buffer.data).assumingMemoryBound(to: UInt8.self)
        return pixels[y * buffer.bytesPerRow + x]
    }
}
