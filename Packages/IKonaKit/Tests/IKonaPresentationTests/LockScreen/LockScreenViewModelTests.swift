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
        #expect(!model.isLocked && !model.isPresented)
        observe.send(.locked)
        #expect(await eventually { model.isLocked && model.isPresented })
        observe.send(.unlocked)
        #expect(await eventually { !model.isLocked && model.isPresented })
    }

    @Test("a lock on its way out keeps the shackle as it was")
    func hidingKeepsShackle() async {
        let observe = StubObserveScreenLockUseCase()
        let model = LockScreenViewModel(observeScreenLockUseCase: observe)
        let task = Task { await model.observe() }
        defer { task.cancel() }
        observe.send(.locked)
        #expect(await eventually { model.isPresented })
        observe.send(.hidden)
        #expect(await eventually { !model.isPresented })
        #expect(model.isLocked)
    }
}
