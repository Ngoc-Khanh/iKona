@testable import IKonaPresentation
import Testing

@Suite("Widget visibility during the compact handoff")
struct IslandSwapVisibilityTests {
    @Test("the outgoing icon is still fading while its wing visibly retracts")
    func closing() {
        #expect(IslandSwapVisibility.opacity(openness: 1, closing: true) == 1)
        let early = IslandSwapVisibility.opacity(openness: 0.9, closing: true)
        let later = IslandSwapVisibility.opacity(openness: 0.75, closing: true)
        #expect(1 > early && early > later && later > 0)
        #expect(IslandSwapVisibility.opacity(openness: 0.5, closing: true) == 0)
    }

    @Test("the incoming icon waits for the sides, then sharpens without overshooting")
    func opening() {
        #expect(IslandSwapVisibility.opacity(openness: 2.0 / 3, closing: false) == 0)
        let partial = IslandSwapVisibility.opacity(openness: 0.83, closing: false)
        #expect(partial > 0 && partial < 1)
        #expect(IslandSwapVisibility.opacity(openness: 1.02, closing: false) == 1)
    }
}
