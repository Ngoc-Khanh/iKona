import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("SystemScreenTakeoverSource")
struct SystemScreenTakeoverSourceTests {
    @Test("Mission Control and a full-screen app are reported while unlocked")
    func unlocked() {
        let takeover = SystemScreenTakeoverSource.takeover(
            isLocked: false, isMissionControlOpen: true, isFullScreenAppShown: true
        )
        #expect(takeover == ScreenTakeover(isMissionControlOpen: true, isFullScreenAppShown: true))
    }

    @Test("nothing is reported while the screen is locked")
    func locked() {
        let takeover = SystemScreenTakeoverSource.takeover(
            isLocked: true, isMissionControlOpen: true, isFullScreenAppShown: true
        )
        #expect(takeover == .none)
    }
}
