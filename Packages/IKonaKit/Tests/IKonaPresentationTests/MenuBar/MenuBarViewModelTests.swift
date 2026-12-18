import IKonaApplication
import IKonaPresentation
import Testing

@MainActor
@Suite("MenuBarViewModel")
struct MenuBarViewModelTests {
    @Test("show demo activity runs the use case")
    func showDemo() async {
        let showDemoUseCase = SpyShowDemoIslandActivityUseCase()
        await MenuBarViewModel(showDemoIslandActivityUseCase: showDemoUseCase).showDemoActivity()
        #expect(await showDemoUseCase.callCount == 1)
    }

    @Test("the version item shows the version alone")
    func version() {
        let viewModel = MenuBarViewModel(showDemoIslandActivityUseCase: nil, appVersion: "1.0.0")
        #expect(viewModel.versionText == "1.0.0")
    }

    @Test("no version hides the version item", arguments: [nil, ""])
    func noVersion(appVersion: String?) {
        let viewModel = MenuBarViewModel(showDemoIslandActivityUseCase: nil, appVersion: appVersion)
        #expect(viewModel.versionText == nil)
    }

    @Test("show demo returns normally when the use case fails")
    func showDemoHandlesFailure() async {
        let failingUseCase = StubThrowingShowDemoIslandActivityUseCase()
        await MenuBarViewModel(showDemoIslandActivityUseCase: failingUseCase).showDemoActivity()
        #expect(await failingUseCase.called)
    }

}
