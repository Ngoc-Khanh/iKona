import IKonaDomain
import IKonaPresentation
import Testing

@MainActor
@Suite("GeneralSettingsViewModel")
struct GeneralSettingsViewModelTests {
    private let getLaunchAtLogin = StubGetLaunchAtLoginUseCase(status: .enabled)
    private let getLanguage = StubGetAppLanguageUseCase(language: .english)
    private let setLanguage = SpySetAppLanguageUseCase()
    private let openLoginItems = SpyOpenLoginItemsSettingsUseCase()

    private func makeViewModel(
        setLaunchAtLogin: SpySetLaunchAtLoginUseCase = SpySetLaunchAtLoginUseCase(),
        relaunch: SpyRelaunchAppUseCase = SpyRelaunchAppUseCase()
    ) -> GeneralSettingsViewModel {
        GeneralSettingsViewModel(
            getLaunchAtLoginUseCase: getLaunchAtLogin,
            setLaunchAtLoginUseCase: setLaunchAtLogin,
            openLoginItemsSettingsUseCase: openLoginItems,
            getAppLanguageUseCase: getLanguage,
            setAppLanguageUseCase: setLanguage,
            relaunchAppUseCase: relaunch
        )
    }

    @Test("load reads the login item status and the language")
    func load() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        #expect(viewModel.launchAtLogin == .enabled)
        #expect(viewModel.language == .english)
        #expect(!viewModel.needsRelaunch)
    }

    @Test("neither setting is saved before loading")
    func settersBeforeLoad() async {
        let setLogin = SpySetLaunchAtLoginUseCase()
        let viewModel = makeViewModel(setLaunchAtLogin: setLogin)
        await viewModel.setLaunchAtLogin(true)
        await viewModel.selectLanguage(.vietnamese)
        #expect(await setLogin.requests.isEmpty)
        #expect(await setLanguage.languages.isEmpty)
    }

    @Test("a refused language change keeps the last saved language")
    func selectLanguageFailure() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        await viewModel.selectLanguage(.vietnamese)
        await setLanguage.reject(.english)
        await viewModel.selectLanguage(.english)
        #expect(await setLanguage.languages == [.vietnamese, .english])
        #expect(viewModel.language == .vietnamese)
        #expect(viewModel.needsRelaunch)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("turning launch at login on shows the status the system reports")
    func setLaunchAtLogin() async {
        let setUseCase = SpySetLaunchAtLoginUseCase(resultStatus: .requiresApproval)
        let viewModel = makeViewModel(setLaunchAtLogin: setUseCase)

        await viewModel.load()
        await viewModel.setLaunchAtLogin(true)

        #expect(await setUseCase.requests == [true])
        #expect(viewModel.launchAtLogin == .requiresApproval)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("a refused login item change shows a message and keeps the status")
    func setLaunchAtLoginFailure() async {
        let viewModel = makeViewModel(setLaunchAtLogin: SpySetLaunchAtLoginUseCase(fails: true))
        await viewModel.load()

        await viewModel.setLaunchAtLogin(false)

        #expect(viewModel.launchAtLogin == .enabled)
        #expect(viewModel.errorMessage != nil)
    }

    @Test("open login items asks the use case")
    func openLoginItemsSettings() async {
        await makeViewModel().openLoginItemsSettings()
        #expect(await openLoginItems.callCount == 1)
    }

    @Test("a language other than the launch language needs a relaunch; going back does not")
    func needsRelaunch() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        await viewModel.selectLanguage(.vietnamese)
        #expect(viewModel.language == .vietnamese)
        #expect(viewModel.needsRelaunch)

        await viewModel.selectLanguage(.english)
        #expect(!viewModel.needsRelaunch)
        #expect(await setLanguage.languages == [.vietnamese, .english])
    }

    @Test("a language change during a save sends no second command")
    func overlappingLanguageChanges() async throws {
        let viewModel = makeViewModel()
        await viewModel.load()
        var gate = await setLanguage.suspendFirstSave().makeAsyncIterator()
        let firstSave = Task { await viewModel.selectLanguage(.vietnamese) }
        let resumeSave = try #require(await gate.next())

        await viewModel.selectLanguage(.system)
        #expect(await setLanguage.languages == [.vietnamese])
        resumeSave.resume()
        await firstSave.value
        #expect(viewModel.language == .vietnamese)
        #expect(viewModel.needsRelaunch)
    }

    @Test("a failed language save releases the picker for a retry")
    func failedSaveReleasesLanguage() async throws {
        let viewModel = makeViewModel()
        await viewModel.load()
        await setLanguage.reject(.vietnamese)
        var gate = await setLanguage.suspendFirstSave().makeAsyncIterator()
        let save = Task { await viewModel.selectLanguage(.vietnamese) }
        let resumeSave = try #require(await gate.next())
        #expect(viewModel.isSavingLanguage)
        #expect(!viewModel.isSavingLaunchAtLogin)
        resumeSave.resume()
        await save.value
        #expect(!viewModel.isSavingLanguage)
        await viewModel.selectLanguage(.system)
        #expect(viewModel.language == .system)
    }

    @Test("reloading keeps the language the app launched with")
    func reloadKeepsLaunchLanguage() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        await getLanguage.set(.vietnamese)

        await viewModel.load()

        #expect(viewModel.language == .vietnamese)
        #expect(viewModel.needsRelaunch)
    }

    @Test("a refresh interrupted after the first load keeps the pane loaded")
    func interruptedRefresh() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        await getLanguage.failReads()
        await viewModel.load()
        #expect(viewModel.isLoaded)
    }

    @Test("a second relaunch is ignored until the first one finishes")
    func overlappingRelaunch() async throws {
        let relaunch = SpyRelaunchAppUseCase(fails: true)
        let viewModel = makeViewModel(relaunch: relaunch)
        var gate = await relaunch.suspendNextCall().makeAsyncIterator()
        let first = Task { await viewModel.relaunch() }
        let resume = try #require(await gate.next())
        await viewModel.relaunch()
        #expect(await relaunch.callCount == 1)
        resume.resume()
        await first.value
        await viewModel.relaunch()
        #expect(await relaunch.callCount == 2)
    }

    @Test("relaunch runs the use case; a failure shows a message")
    func relaunch() async {
        let relaunch = SpyRelaunchAppUseCase()
        await makeViewModel(relaunch: relaunch).relaunch()
        #expect(await relaunch.callCount == 1)

        let failing = makeViewModel(relaunch: SpyRelaunchAppUseCase(fails: true))
        await failing.relaunch()
        #expect(failing.errorMessage != nil)
    }
}
