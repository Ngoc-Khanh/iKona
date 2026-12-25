import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("DistributedNotificationScreenLockSource")
struct DistributedNotificationScreenLockSourceTests {
    private let key = DistributedNotificationScreenLockSource.sessionLockedKey

    @Test("a session marked locked is locked")
    func locked() {
        #expect(DistributedNotificationScreenLockSource.state(fromSession: [key: true]) == .locked)
    }

    @Test("a session not marked locked, or no session, is unlocked")
    func unlocked() {
        #expect(DistributedNotificationScreenLockSource.state(fromSession: [key: false]) == .unlocked)
        #expect(DistributedNotificationScreenLockSource.state(fromSession: ["kCGSSessionOnConsoleKey": true]) == .unlocked)
        #expect(DistributedNotificationScreenLockSource.state(fromSession: nil) == .unlocked)
    }
}
