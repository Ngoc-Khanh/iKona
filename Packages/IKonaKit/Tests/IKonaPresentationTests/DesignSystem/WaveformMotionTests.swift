@testable import IKonaPresentation
import Testing

@Suite("WaveformMotion")
struct WaveformMotionTests {
    @Test("a bar's loop is sampled for its whole length")
    func length() {
        #expect(WaveformMotion.levels(bar: 0).count == WaveformMotion.stepsPerLoop * WaveformMotion.samplesPerStep)
    }

    @Test("the motion is continuous, also where the loop starts over")
    func continuity() {
        for bar in 0..<5 {
            let levels = WaveformMotion.levels(bar: bar)
            let jumps = zip(levels, levels.dropFirst() + levels.prefix(1)).map { abs($1 - $0) }
            #expect(jumps.allSatisfy { $0 < 0.12 })
        }
    }

    @Test("levels stay near the range of the targets, allowing for the spring's bounce")
    func range() {
        for bar in 0..<5 {
            #expect(WaveformMotion.levels(bar: bar).allSatisfy { $0 > 0.1 && $0 < 1.15 })
        }
    }

    @Test("neighbouring bars move differently")
    func neighbours() {
        #expect(WaveformMotion.levels(bar: 0) != WaveformMotion.levels(bar: 1))
    }
}
