import IKonaApplication
import IKonaDomain
import Testing

@Suite("OpenBatterySettingsUseCase")
struct OpenBatterySettingsUseCaseTests {
    @Test("opens Battery settings through the port")
    func opens() async throws {
        let opener = SpyBatterySettingsOpener()
        try await DefaultOpenBatterySettingsUseCase(batterySettingsOpener: opener).execute()
        #expect(await opener.openCount == 1)
    }
}
