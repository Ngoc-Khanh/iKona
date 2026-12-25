import IKonaDomain

public struct DefaultOpenBatterySettingsUseCase: OpenBatterySettingsUseCase {
    private let batterySettingsOpener: any BatterySettingsOpener

    public init(batterySettingsOpener: any BatterySettingsOpener) {
        self.batterySettingsOpener = batterySettingsOpener
    }

    public func execute(_ command: Void) async throws {
        try await batterySettingsOpener.open()
    }
}
