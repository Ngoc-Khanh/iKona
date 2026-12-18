import IKonaApplication
import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("BatteryViewModel")
struct BatteryViewModelTests {
    @Test("follows notices and preferences and keeps the last notice after it clears")
    func observes() async {
        let notices = StubObserveBatteryNotificationUseCase()
        let preferences = StubObserveBatteryPreferencesUseCase()
        let model = BatteryViewModel(
            observeBatteryNotificationUseCase: notices,
            observeBatteryPreferencesUseCase: preferences
        )
        let task = Task { await model.observe() }
        defer { task.cancel() }
        var value = BatteryPreferences.default
        value.hidesPercentage = true
        let snapshot = BatteryNotificationSnapshot(
            activityID: "battery.notification.1",
            generation: 1,
            kind: .charging,
            status: BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true)
        )

        preferences.send(value)
        notices.send(snapshot)
        #expect(await eventually { model.snapshot == snapshot && model.preferences == value })
        #expect(model.displayedSnapshot == snapshot)

        notices.send(nil)
        #expect(await eventually { model.snapshot == nil })
        #expect(model.displayedSnapshot == snapshot)
    }
}

private func eventually(_ condition: @MainActor () async -> Bool) async -> Bool {
    for _ in 0..<200 {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return false
}
