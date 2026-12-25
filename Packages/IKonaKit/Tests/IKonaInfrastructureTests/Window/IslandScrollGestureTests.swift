import CoreGraphics
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("IslandScrollGesture")
struct IslandScrollGestureTests {
    private typealias Sample = IslandScrollGesture.Sample
    private var gesture = IslandScrollGesture()

    private mutating func inputs(_ samples: [Sample]) -> [IslandPullInput] {
        samples.flatMap { gesture.handle($0).inputs }
    }

    @Test("two fingers pull the island until they lift, and the momentum after goes nowhere")
    mutating func trackpad() {
        #expect(inputs([
            .init(phase: .began), .init(phase: .changed, deltaY: -4), .init(phase: .changed, deltaY: -9),
            .init(phase: .changed), .init(phase: .ended),
        ]) == [.began, .moved(-4), .moved(-9), .ended])
        #expect(gesture.handle(.init(phase: .momentum, deltaY: -30)) == .init(isConsumed: true))
    }

    @Test("a cancelled scroll cancels the pull")
    mutating func cancelled() {
        #expect(inputs([.init(phase: .began, deltaY: 3), .init(phase: .cancelled)]) == [.began, .moved(3), .cancelled])
    }

    @Test("a sideways scroll, and one that began elsewhere, never pull")
    mutating func ignored() {
        #expect(inputs([.init(phase: .began, deltaX: 5, deltaY: 2), .init(phase: .changed, deltaY: 40), .init(phase: .ended)]) == [])
        #expect(inputs([.init(phase: .began, deltaY: 5, isOverIsland: false), .init(phase: .changed, deltaY: 40)]) == [])
        #expect(inputs([.init(phase: .ended), .init(phase: .changed, deltaY: 40)]) == [])
    }

    @Test("a list that can still move keeps the whole gesture, momentum included")
    mutating func list() {
        #expect(inputs([
            .init(phase: .began, deltaY: -5, listCanScroll: true), .init(phase: .changed, deltaY: -60), .init(phase: .ended),
        ]) == [])
        #expect(!gesture.handle(.init(phase: .momentum, deltaY: -30)).isConsumed)
    }

    @Test("a list at its end lets the next gesture pull")
    mutating func listAtEnd() {
        #expect(inputs([.init(phase: .began, deltaY: -5)]) == [.began, .moved(-5)])
    }

    @Test("the island closing during a pull cancels it")
    mutating func closing() {
        #expect(inputs([
            .init(phase: .began, deltaY: 5), .init(phase: .changed, deltaY: 5, isOverIsland: false),
            .init(phase: .changed, deltaY: 5), .init(phase: .ended),
        ]) == [.began, .moved(5), .cancelled])
    }

    @Test("wheel notches count the same whatever their acceleration, until the wheel rests")
    mutating func wheel() {
        let first = gesture.handle(.init(phase: .wheel, deltaY: 1))
        #expect(first == .init(inputs: [.began, .moved(64)], isConsumed: true, awaitsWheelRest: true))
        #expect(inputs([.init(phase: .wheel, deltaY: 7), .init(phase: .wheel, deltaY: -1)]) == [.moved(64), .moved(-64)])
        #expect(gesture.wheelDidRest() == [.ended])
        #expect(gesture.wheelDidRest() == [])
    }

    @Test("a wheel that reports points moves by them")
    mutating func preciseWheel() {
        #expect(inputs([.init(phase: .wheel, deltaY: 6, isPrecise: true), .init(phase: .wheel, deltaY: 200, isPrecise: true)])
            == [.began, .moved(6), .moved(64)])
    }

    @Test("turning the wheel through a list to its end does not pull the island")
    mutating func wheelOverList() {
        #expect(inputs([.init(phase: .wheel, deltaY: -1, listCanScroll: true), .init(phase: .wheel, deltaY: -1)]) == [])
        #expect(gesture.wheelDidRest() == [])
        #expect(inputs([.init(phase: .wheel, deltaY: -1)]) == [.began, .moved(-64)])
    }

    @Test("a list can move only towards content it hides", arguments: [true, false])
    func canScroll(isFlipped: Bool) {
        let document = CGRect(x: 0, y: 0, width: 100, height: 300)
        func canScroll(_ y: CGFloat, _ delta: CGFloat) -> Bool {
            let visible = CGRect(x: 0, y: isFlipped ? y : 200 - y, width: 100, height: 100)
            return IslandScrollGesture.canScroll(visible: visible, document: document, isFlipped: isFlipped, deltaY: delta)
        }
        #expect(!canScroll(0, 5) && canScroll(0, -5))
        #expect(canScroll(100, 5) && canScroll(100, -5))
        #expect(canScroll(200, 5) && !canScroll(200, -5))
    }
}
