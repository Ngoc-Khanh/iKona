/// Plays the low battery alert sound. Implemented in IKonaInfrastructure.
public protocol BatteryAlertSoundPlayer: Sendable {
    func playLowBatteryAlert() async
}
