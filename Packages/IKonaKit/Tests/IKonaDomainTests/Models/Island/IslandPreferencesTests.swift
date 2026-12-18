import IKonaDomain
import Testing

@Suite("IslandPreferences")
struct IslandPreferencesTests {
    @Test("defaults keep Phase 2 behaviour: automatic display, hover on, 0.3 s delay; haptic feedback on")
    func defaults() {
        #expect(IslandPreferences.default == IslandPreferences(
            display: .automatic,
            expandsOnHover: true,
            hoverDelay: .milliseconds(300),
            playsHapticFeedback: true
        ))
    }

    @Test("the hover delay ranges from 0.1 s to 1 s and contains the default")
    func hoverDelayRange() {
        #expect(IslandPreferences.hoverDelayRange == .milliseconds(100) ... .seconds(1))
        #expect(IslandPreferences.hoverDelayRange.contains(IslandPreferences.default.hoverDelay))
    }
}
