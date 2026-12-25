import IKonaDomain
import Testing

@Suite("IslandPullStretch")
struct IslandPullStretchTests {
    @Test("the island gives less the further it is pulled, and never more than its maximum")
    func resists() {
        #expect(IslandPullStretch.height(forTravel: 0) == 0)
        #expect(abs(IslandPullStretch.height(forTravel: 80) - 7.18) < 0.01)
        #expect(IslandPullStretch.height(forTravel: 40) > IslandPullStretch.height(forTravel: 80) / 2)
        #expect(IslandPullStretch.height(forTravel: 10_000) <= IslandPullStretch.maximumHeight)
    }
}
