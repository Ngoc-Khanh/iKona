import IKonaApplication
import IKonaDomain
import Testing

@Suite("Settings use cases")
struct SettingsUseCasesTests {
    @Test("get launch at login reports the system status")
    func getLaunchAtLogin() async throws {
        let service = FakeLoginItemService(status: .requiresApproval)
        let result = try await DefaultGetLaunchAtLoginUseCase(loginItemService: service).execute()
        #expect(result.status == .requiresApproval)
    }

    @Test("set launch at login returns the status the system reports afterwards")
    func setLaunchAtLogin() async throws {
        let service = FakeLoginItemService()
        await service.configure(statusAfterEnabling: .requiresApproval)
        let useCase = DefaultSetLaunchAtLoginUseCase(loginItemService: service)

        #expect(try await useCase.execute(SetLaunchAtLoginCommand(isEnabled: true)).status == .requiresApproval)
        #expect(try await useCase.execute(SetLaunchAtLoginCommand(isEnabled: false)).status == .disabled)
    }

    @Test("a refused login item update reaches the caller")
    func setLaunchAtLoginFailure() async {
        let service = FakeLoginItemService()
        await service.configure(failsUpdates: true)
        let useCase = DefaultSetLaunchAtLoginUseCase(loginItemService: service)

        await #expect(throws: AppSettingsError.loginItemUpdateFailed) {
            try await useCase.execute(SetLaunchAtLoginCommand(isEnabled: true))
        }
    }

    @Test("open login items settings asks the system")
    func openLoginItems() async throws {
        let service = FakeLoginItemService()
        try await DefaultOpenLoginItemsSettingsUseCase(loginItemService: service).execute()
        #expect(await service.openCount == 1)
    }

    @Test("language is read and saved through the repository")
    func language() async throws {
        let repository = FakeAppLanguageRepository(language: .english)
        #expect(try await DefaultGetAppLanguageUseCase(appLanguageRepository: repository).execute().language == .english)

        try await DefaultSetAppLanguageUseCase(appLanguageRepository: repository)
            .execute(SetAppLanguageCommand(language: .vietnamese))

        #expect(await repository.language == .vietnamese)
    }

    @Test("relaunch asks the relauncher and passes its failure on")
    func relaunch() async throws {
        let relauncher = SpyAppRelauncher()
        try await DefaultRelaunchAppUseCase(appRelauncher: relauncher).execute()
        #expect(await relauncher.callCount == 1)

        let failing = DefaultRelaunchAppUseCase(appRelauncher: SpyAppRelauncher(fails: true))
        await #expect(throws: AppSettingsError.relaunchFailed) { try await failing.execute() }
    }

    @Test("copy text puts the text on the pasteboard")
    func copyText() async throws {
        let pasteboard = SpyPasteboard()
        try await DefaultCopyTextUseCase(pasteboard: pasteboard).execute(CopyTextCommand(text: "iKona 1.0.0 (1)"))
        #expect(await pasteboard.copiedTexts == ["iKona 1.0.0 (1)"])
    }
}
