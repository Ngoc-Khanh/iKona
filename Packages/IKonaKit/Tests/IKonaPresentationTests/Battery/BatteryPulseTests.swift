import Foundation
@testable import IKonaPresentation
import Testing

@Suite("BatteryPulse")
struct BatteryPulseTests {
    @Test("grows from the fill, fades and rests on a 2 s cycle")
    func cycle() {
        let cycle = BatteryPulse.cycle
        #expect(cycle.duration == .seconds(2))
        // 0 s, 0.6 s, gone at 1.2 s, then at rest until 2 s.
        #expect(cycle.keyTimes == [0, 0.3, 0.6, 1])
        #expect(cycle.sizes == [CGSize(width: 13, height: 20), CGSize(width: 27, height: 29),
                                CGSize(width: 31, height: 31), CGSize(width: 31, height: 31)])
        #expect(cycle.opacities == [1, 0.75, 0, 0])
    }
}
