import IKonaDomain
import Testing

@Suite("IslandPreferences")
struct IslandPreferencesTests {
    @Test("defaults: automatic display, hover on after 1 s, haptic feedback on")
    func defaults() {
        #expect(IslandPreferences.default == IslandPreferences(
            display: .automatic,
            expandsOnHover: true,
            hoverDelay: .seconds(1),
            playsHapticFeedback: true
        ))
    }

    @Test("the hover delay ranges from 1 s to 5 s and contains the default")
    func hoverDelayRange() {
        #expect(IslandPreferences.hoverDelayRange == .seconds(1) ... .seconds(5))
        #expect(IslandPreferences.hoverDelayRange.contains(IslandPreferences.default.hoverDelay))
    }
}
