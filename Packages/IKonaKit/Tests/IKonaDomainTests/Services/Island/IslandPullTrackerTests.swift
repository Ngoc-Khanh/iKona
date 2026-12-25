import IKonaDomain
import Testing

@Suite("IslandPullTracker")
struct IslandPullTrackerTests {
    private func run(_ inputs: [IslandPullInput]) -> [IslandPull?] {
        var tracker = IslandPullTracker()
        return inputs.map { tracker.apply($0) }
    }

    @Test("a pull far enough is armed when released")
    func armsAtEighty() {
        let pulls = run([.began, .moved(-50), .moved(-29), .moved(-1), .ended])
        #expect(pulls[0] == nil)
        #expect(pulls[1] == IslandPull(direction: .up, travel: 50))
        #expect(pulls[2]?.isArmed == false)
        #expect(pulls[3]?.isArmed == true)
        #expect(pulls[4] == IslandPull(direction: .up, travel: 80, isArmed: true, phase: .released))
    }

    @Test("half a pull is not armed when released")
    func halfPull() {
        let pulls = run([.began, .moved(45), .ended])
        #expect(pulls.last == IslandPull(direction: .down, travel: 45, phase: .released))
    }

    @Test("an armed pull stays armed until it is pulled back below 68 pt, and arms again at 80")
    func disarms() {
        let pulls = run([.began, .moved(90), .moved(-22), .moved(-1), .moved(12), .moved(1)])
        #expect(pulls.map { $0?.isArmed } == [nil, true, true, false, false, true])
    }

    @Test("pulling back past the start only undoes the pull; it never turns into the other direction")
    func pullingBack() {
        let pulls = run([.began, .moved(60), .moved(-100), .moved(10), .ended])
        #expect(pulls[2] == IslandPull(direction: .down, travel: 0))
        #expect(pulls[3] == IslandPull(direction: .down, travel: 10))
        #expect(pulls[4]?.direction == .down)
        #expect(pulls[4]?.isArmed == false)
    }

    @Test("a cancelled pull is never armed")
    func cancelled() {
        #expect(run([.began, .moved(120), .cancelled]).last == IslandPull(direction: .down, travel: 120, phase: .cancelled))
    }

    @Test("nothing happens before the first movement or after the end")
    func outsideAPull() {
        #expect(run([.moved(50), .ended, .began, .moved(0), .ended, .moved(90)]) == Array(repeating: nil, count: 6))
    }

    @Test("a new pull starts from nothing")
    func newPull() {
        #expect(run([.began, .moved(100), .ended, .began, .moved(-10)]).last == IslandPull(direction: .up, travel: 10))
    }

    @Test("one wheel notch is not enough, two are")
    func wheel() {
        let notch = IslandPullTracker.wheelNotch
        #expect(run([.began, .moved(notch), .ended]).last??.isArmed == false)
        let two = run([.began, .moved(notch), .moved(notch), .ended])
        #expect(two.last??.isArmed == true)
    }

    @Test("a click switches by itself, and ends the turn of the wheel it came with")
    func click() {
        let click = IslandPull(direction: .down, travel: 0, phase: .clicked)
        #expect(run([.clicked]) == [click])
        #expect(run([.began, .moved(-64), .clicked, .moved(-64), .ended]).suffix(3) == [click, nil, nil])
    }
}
