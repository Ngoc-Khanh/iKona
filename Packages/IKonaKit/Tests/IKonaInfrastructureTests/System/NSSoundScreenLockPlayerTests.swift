import AppKit
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("NSSoundScreenLockPlayer")
struct NSSoundScreenLockPlayerTests {
    @Test("both sounds ship with the app and are as short as a click")
    func bundledSounds() throws {
        for sound in [NSSoundScreenLockPlayer.lockSound(), NSSoundScreenLockPlayer.unlockSound()] {
            let duration = try #require(sound).duration
            #expect(duration > 0.1 && duration < 0.3)
        }
    }
}
