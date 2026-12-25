/// Plays the sounds of the island's lock. Implemented in IKonaInfrastructure.
public protocol ScreenLockSoundPlayer: Sendable {
    func playLock() async
    func playUnlock() async
}
