import IKonaDomain
import Testing

@Suite("ScreenTakeover")
struct ScreenTakeoverTests {
    @Test("Mission Control or a full-screen app makes a takeover active")
    func active() {
        #expect(ScreenTakeover(isMissionControlOpen: true, isFullScreenAppShown: false).isActive)
        #expect(ScreenTakeover(isMissionControlOpen: false, isFullScreenAppShown: true).isActive)
    }

    @Test("no takeover is inactive")
    func inactive() {
        #expect(!ScreenTakeover.none.isActive)
    }
}
