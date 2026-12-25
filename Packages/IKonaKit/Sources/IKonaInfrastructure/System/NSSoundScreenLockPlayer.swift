import AppKit
import IKonaDomain

/// Plays iKona's own lock and unlock clicks, made by `scripts/make-lock-sounds.py`.
@MainActor
public final class NSSoundScreenLockPlayer: ScreenLockSoundPlayer {
    private lazy var lock = Self.lockSound()
    private lazy var unlock = Self.unlockSound()

    public init() {}

    public func playLock() async { play(lock, stopping: unlock) }

    public func playUnlock() async { play(unlock, stopping: lock) }

    static func lockSound() -> NSSound? { sound(named: "lock") }

    static func unlockSound() -> NSSound? { sound(named: "unlock") }

    private static func sound(named name: String) -> NSSound? {
        Bundle.module.url(forResource: name, withExtension: "wav").flatMap { NSSound(contentsOf: $0, byReference: true) }
    }

    private func play(_ sound: NSSound?, stopping other: NSSound?) {
        other?.stop()
        sound?.stop()
        sound?.play()
    }
}
