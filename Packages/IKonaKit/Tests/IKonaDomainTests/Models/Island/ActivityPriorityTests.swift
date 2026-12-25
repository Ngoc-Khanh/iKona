import IKonaDomain
import Testing

@Suite("ActivityPriority")
struct ActivityPriorityTests {
    @Test("priorities are ordered from background to critical")
    func ordering() {
        #expect(ActivityPriority.background < .low)
        #expect(ActivityPriority.low < .normal)
        #expect(ActivityPriority.normal < .high)
        #expect(ActivityPriority.high < .critical)
    }
}
