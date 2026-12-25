import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("LockScreenSettingsViewModel")
struct LockScreenSettingsViewModelTests {
    private let observe = StubObserveLockScreenPreferencesUseCase()
    private let update = SpyUpdateLockScreenPreferencesUseCase()

    @Test("ignores changes until the preferences load")
    func waitsForLoad() async {
        let model = makeModel()
        await model.setEnabled(false)
        #expect(await update.values.isEmpty)
        #expect(model.preferences == .default)
    }

    @Test("loads preferences and saves a toggle")
    func toggles() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })
        await model.setEnabled(false)
        #expect(!model.preferences.isEnabled)
        #expect(await update.values == [LockScreenPreferences(isEnabled: false)])
    }

    @Test("saves the sound choice without touching the icon's")
    func togglesSounds() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })
        await model.setPlaysSounds(false)
        #expect(await update.values == [LockScreenPreferences(isEnabled: true, playsSounds: false)])
    }

    @Test("a failed save restores the confirmed preferences")
    func failedSave() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.default)
        #expect(await eventually { model.isLoaded })
        await update.failNext()
        await model.setEnabled(false)
        #expect(model.preferences == .default)
    }

    private func makeModel() -> LockScreenSettingsViewModel {
        LockScreenSettingsViewModel(
            observeLockScreenPreferencesUseCase: observe,
            updateLockScreenPreferencesUseCase: update
        )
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
