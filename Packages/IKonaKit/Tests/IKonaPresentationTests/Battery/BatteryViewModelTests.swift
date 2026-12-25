import IKonaApplication
import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("BatteryViewModel")
struct BatteryViewModelTests {
    @Test("follows notices and keeps the last one after it clears")
    func observes() async {
        let notices = StubObserveBatteryNotificationUseCase()
        let model = BatteryViewModel(observeBatteryNotificationUseCase: notices,
                                     openBatterySettingsUseCase: SpyOpenBatterySettingsUseCase())
        let task = Task { await model.observe() }
        defer { task.cancel() }
        let snapshot = BatteryNotificationSnapshot(
            activityID: "battery.notification.1", generation: 1, kind: .charging,
            status: BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true)
        )
        notices.send(snapshot)
        #expect(await eventually { model.snapshot == snapshot })
        #expect(model.displayedSnapshot == snapshot)
        notices.send(nil)
        #expect(await eventually { model.snapshot == nil })
        #expect(model.displayedSnapshot == snapshot)
    }

    @Test("opens Battery settings through its use case")
    func opensSettings() async {
        let open = SpyOpenBatterySettingsUseCase()
        let model = BatteryViewModel(observeBatteryNotificationUseCase: StubObserveBatteryNotificationUseCase(),
                                     openBatterySettingsUseCase: open)
        await model.openSettings()
        #expect(await open.callCount == 1)
    }
}

private func eventually(_ condition: @MainActor () async -> Bool) async -> Bool {
    for _ in 0..<200 {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return false
}
