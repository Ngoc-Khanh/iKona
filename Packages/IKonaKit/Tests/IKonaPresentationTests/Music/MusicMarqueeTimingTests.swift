import Foundation
@testable import IKonaPresentation
import Testing

@Suite("MusicMarqueeTiming")
struct MusicMarqueeTimingTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)
    private let rest = MusicMarqueeTiming.rest
    private let speed = MusicMarqueeTiming.speed

    private func date(_ seconds: TimeInterval) -> Date {
        start.addingTimeInterval(seconds)
    }

    /// Where Core Animation puts the strip `seconds` after the start: linear between the key frames.
    private func offset(_ timing: MusicMarqueeTiming, at seconds: TimeInterval, distance: CGFloat) -> CGFloat {
        guard let glide = timing.glide(distance: distance) else { return 0 }
        let lap = glide.lap / .seconds(1)
        let progress = seconds.truncatingRemainder(dividingBy: lap) / lap
        guard let next = glide.keyTimes.firstIndex(where: { $0 > progress }) else { return glide.offsets.last ?? 0 }
        let share = (progress - glide.keyTimes[next - 1]) / (glide.keyTimes[next] - glide.keyTimes[next - 1])
        let offset = glide.offsets[next - 1] + (glide.offsets[next] - glide.offsets[next - 1]) * CGFloat(share)
        // Rounded so the floating-point shares compare exactly.
        return (offset * 1_000).rounded() / 1_000
    }

    @Test("the text rests at the start before it moves")
    func rests() {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        #expect(offset(timing, at: 0, distance: 120) == 0)
        #expect(offset(timing, at: rest - 0.01, distance: 120) == 0)
    }

    @Test("after the rest the text glides left at a constant speed")
    func glides() {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        #expect(offset(timing, at: rest + 1, distance: 120) == -speed)
    }

    @Test("a shorter text stops at its own distance while the longest one finishes")
    func shorterTextWaits() {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        #expect(offset(timing, at: rest + 3, distance: 60) == -60)
        #expect(offset(timing, at: rest + 3, distance: 120) == -3 * speed)
    }

    @Test("the group starts over once the longest text has gone its whole distance")
    func startsOver() {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        let cycle = rest + 120 / speed
        #expect(timing.cycle == cycle)
        #expect(offset(timing, at: cycle + 0.5, distance: 120) == 0)
        #expect(offset(timing, at: cycle + rest + 1, distance: 60) == -speed)
    }

    @Test("text that fits does not move", arguments: [0.0, 5.0])
    func fits(seconds: TimeInterval) {
        #expect(MusicMarqueeTiming(startDate: start, longestDistance: 0).glide(distance: 0) == nil)
        #expect(MusicMarqueeTiming(startDate: start, longestDistance: 80).glide(distance: 0) == nil)
        #expect(offset(MusicMarqueeTiming(startDate: start, longestDistance: 0), at: seconds, distance: 0) == 0)
    }

    @Test("a scrolling line shows its end after the rest and the glide that brings the end into view")
    func revealsEndBeforeTheLap() {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        #expect(timing.revealDate(of: 60) == date(rest + 60 / speed))
    }

    @Test("a line that fits has nothing more to show")
    func fittingLineIsShownAtOnce() {
        #expect(MusicMarqueeTiming(startDate: start, longestDistance: 0).revealDate(of: 0) == start)
        #expect(MusicMarqueeTiming(startDate: start, longestDistance: 120).revealDate(of: 0) == start)
    }

    @Test("the loop starts where the group started and lasts one cycle")
    func loopKeepsTheGroupInStep() throws {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        let glide = try #require(timing.glide(distance: 60))
        #expect(glide.startDate == start)
        #expect(glide.lap == .seconds(timing.cycle))
        #expect(glide.keyTimes.first == 0 && glide.keyTimes.last == 1)
        #expect(glide.keyTimes == glide.keyTimes.sorted())
        #expect(glide.offsets.count == glide.keyTimes.count)
    }

    @Test("the offset at a date is where the glide has the text then", arguments: [0.0, 0.5, 2.25, 5.0, 9.0])
    func offsetAtADate(seconds: TimeInterval) {
        let timing = MusicMarqueeTiming(startDate: start, longestDistance: 120)
        let now = (timing.offset(distance: 60, at: date(seconds)) * 1_000).rounded() / 1_000
        #expect(now == offset(timing, at: seconds, distance: 60))
    }

    @Test("a line that comes back goes on from where it left")
    func comesBack() {
        var memory = MusicMarqueeMemory()
        var clock = start
        memory.show("Long line", clock: &clock, at: date(0))
        memory.show(nil, clock: &clock, at: date(3))
        memory.show("Long line", clock: &clock, at: date(10))
        #expect(clock == date(7))
        memory.show(nil, clock: &clock, at: date(12))
        memory.show("Long line", clock: &clock, at: date(20))
        #expect(clock == date(15))
    }

    @Test("another line starts from the beginning")
    func anotherLine() {
        var memory = MusicMarqueeMemory()
        var clock = start
        memory.show("First", clock: &clock, at: date(0))
        memory.show(nil, clock: &clock, at: date(3))
        memory.show("Second", clock: &clock, at: date(10))
        #expect(clock == date(10))
        memory.show("Third", clock: &clock, at: date(14))
        #expect(clock == date(14))
    }
}
