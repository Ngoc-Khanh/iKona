import IKonaApplication
import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("BatterySettingsViewModel")
struct BatterySettingsViewModelTests {
    private let observe = StubObserveBatteryPreferencesUseCase()
    private let update = SpyUpdateBatteryPreferencesUseCase()

    private func makeModel() -> BatterySettingsViewModel {
        BatterySettingsViewModel(
            observeBatteryPreferencesUseCase: observe,
            updateBatteryPreferencesUseCase: update
        )
    }

    @Test("changes wait until preferences have loaded")
    func ignoresChangesBeforeLoad() async {
        let model = makeModel()
        await model.setPlaysSoundOnLowBattery(false)
        #expect(model.preferences.playsSoundOnLowBattery)
        #expect(await update.values.isEmpty)
    }

    @Test("invalid duration inputs are ignored before preferences load")
    func ignoresInvalidDurationBeforeLoad() async {
        let model = makeModel()
        await model.setDuration(seconds: .nan)
        await model.setDuration(seconds: .infinity)
        #expect(!model.isLoaded)
        #expect(await update.values.isEmpty)
    }

    @Test("invalid duration after loading does not change or save preferences")
    func ignoresInvalidDurationAfterLoad() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })

        await model.setDuration(seconds: .nan)
        #expect(model.preferences == .default)
        #expect(await update.values.isEmpty)
    }

    @Test("very large durations are bounded before conversion")
    func boundsVeryLargeDuration() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })

        await model.setDuration(seconds: 1e300)
        #expect(await update.values.last?.displayDuration == BatteryPreferences.durationRange.upperBound)
        #expect(model.preferences.displayDuration <= BatteryPreferences.durationRange.upperBound)
    }

    @Test("each setting saves the whole preferences")
    func savesSettings() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })

        await model.setLowBatteryThreshold(35)
        await model.setPlaysSoundOnLowBattery(false)
        await model.setNotifiesOnLowPowerMode(false)
        await model.setWarnsOnLowBattery(false)
        await model.setDuration(seconds: 3.5)
        await model.setEnabled(false)

        var expected = BatteryPreferences.default
        expected.lowBatteryThreshold = 35
        expected.playsSoundOnLowBattery = false
        expected.notifiesOnLowPowerMode = false
        expected.warnsOnLowBattery = false
        expected.displayDuration = .milliseconds(3_500)
        expected.isEnabled = false
        #expect(model.preferences == expected)
        #expect(await update.values.last == expected)
        #expect(model.durationSeconds == 3.5)
    }

    @Test("a failed save restores the confirmed preferences")
    func revertsOnFailure() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })

        await update.failNext()
        await model.setEnabled(false)
        #expect(model.preferences == .default)
    }

    @Test("the sidebar says when the feature is off")
    func settingsStatus() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        #expect(model.settingsStatus == nil)
        observe.send(.default)
        #expect(await eventually { model.isLoaded })
        #expect(model.settingsStatus == nil)
        await model.setEnabled(false)
        #expect(model.settingsStatus == .off)
    }
}

private func eventually(_ condition: @MainActor () async -> Bool) async -> Bool {
    for _ in 0..<200 {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return false
}
