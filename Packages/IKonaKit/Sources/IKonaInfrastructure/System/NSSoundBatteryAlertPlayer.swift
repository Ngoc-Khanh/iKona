import AppKit
import IKonaDomain

/// Plays a macOS system alert sound for the low battery notice.
@MainActor
public final class NSSoundBatteryAlertPlayer: BatteryAlertSoundPlayer {
    private static let soundName = "Funk"

    private lazy var sound = NSSound(named: Self.soundName)

    public init() {}

    public func playLowBatteryAlert() async {
        guard let sound else { return }
        sound.stop()
        sound.play()
    }
}
