import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("LockScreenViewModel")
struct LockScreenViewModelTests {
    @Test("follows the state the lock icon shows")
    func followsState() async {
        let observe = StubObserveScreenLockUseCase()
        let model = LockScreenViewModel(observeScreenLockUseCase: observe)
        let task = Task { await model.observe() }
        defer { task.cancel() }
        #expect(!model.isLocked)
        observe.send(.locked)
        #expect(await eventually { model.isLocked })
        observe.send(.unlocked)
        #expect(await eventually { !model.isLocked })
    }
}
