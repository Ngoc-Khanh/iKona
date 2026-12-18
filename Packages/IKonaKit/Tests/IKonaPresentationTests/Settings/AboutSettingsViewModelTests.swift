import Foundation
import IKonaApplication
import IKonaDomain
import IKonaPresentation
import Testing

@MainActor
@Suite("AboutSettingsViewModel")
struct AboutSettingsViewModelTests {
    private let page = URL(string: "https://example.com/v1.1.0")!
    private let dmg = URL(string: "https://example.com/iKona-1.1.0.dmg")!

    private func makeViewModel(
        result: Result<CheckForUpdatesResult, UpdateCheckError>, version: String = "1.0.0",
        channel: ReleaseChannel = .beta, offersDownload: Bool = true,
        copy: SpyCopyTextUseCase = SpyCopyTextUseCase()
    ) -> (AboutSettingsViewModel, SpyCheckForUpdatesUseCase) {
        let check = SpyCheckForUpdatesUseCase(result: result)
        let info = AboutInfo(version: version, build: "7", channel: channel, support: .donate, offersDownload: offersDownload)
        return (AboutSettingsViewModel(info: info, checkForUpdatesUseCase: check, copyTextUseCase: copy), check)
    }

    private func release(downloadURL: URL?) -> AppRelease {
        AppRelease(version: AppVersion("1.1.0")!, isPrerelease: false, pageURL: page, downloadURL: downloadURL)
    }

    @Test("starts idle")
    func idle() {
        #expect(makeViewModel(result: .success(.upToDate)).0.updateState == .idle)
    }

    @Test("sends the running version and channel")
    func command() async {
        let (viewModel, check) = makeViewModel(result: .success(.upToDate), channel: .stable)
        await viewModel.checkForUpdates()
        #expect(await check.commands == [CheckForUpdatesCommand(currentVersion: AppVersion("1.0.0")!, channel: .stable)])
        #expect(viewModel.updateState == .upToDate)
    }

    @Test("a second update check is ignored while the first is in flight")
    func overlappingChecks() async throws {
        let (viewModel, check) = makeViewModel(result: .success(.upToDate))
        var gate = await check.suspendNextCall().makeAsyncIterator()
        let first = Task { await viewModel.checkForUpdates() }
        let resume = try #require(await gate.next())

        #expect(viewModel.updateState == .checking)
        await viewModel.checkForUpdates()
        #expect(await check.commands.count == 1)
        #expect(viewModel.updateState == .checking)

        resume.resume()
        await first.value
        #expect(viewModel.updateState == .upToDate)
    }

    @Test("an available release offers the DMG when the edition downloads")
    func availableWithDownload() async {
        let (viewModel, _) = makeViewModel(result: .success(.available(release(downloadURL: dmg))))
        await viewModel.checkForUpdates()
        #expect(viewModel.updateState == .available(version: "1.1.0", pageURL: page, downloadURL: dmg))
    }

    @Test("without a DMG the download opens the release page")
    func availableWithoutDMG() async {
        let (viewModel, _) = makeViewModel(result: .success(.available(release(downloadURL: nil))))
        await viewModel.checkForUpdates()
        #expect(viewModel.updateState == .available(version: "1.1.0", pageURL: page, downloadURL: page))
    }

    @Test("an edition without downloads gets no download link")
    func availableWithoutDownloads() async {
        let (viewModel, _) = makeViewModel(result: .success(.available(release(downloadURL: dmg))), offersDownload: false)
        await viewModel.checkForUpdates()
        #expect(viewModel.updateState == .available(version: "1.1.0", pageURL: page, downloadURL: nil))
    }

    @Test("a failure shows the message")
    func failure() async {
        let (viewModel, _) = makeViewModel(result: .failure(.networkUnavailable))
        await viewModel.checkForUpdates()
        #expect(viewModel.updateState == .failed(message: AboutSettingsViewModel.failureMessage))
    }

    @Test("an unreadable bundle version fails without asking")
    func unreadableVersion() async {
        let (viewModel, check) = makeViewModel(result: .success(.upToDate), version: "")
        await viewModel.checkForUpdates()
        #expect(await check.commands.isEmpty)
        #expect(viewModel.updateState == .failed(message: AboutSettingsViewModel.failureMessage))
    }

    @Test("a cancelled check returns to idle without showing a failure")
    func cancellation() async {
        let info = AboutInfo(version: "1.0.0", build: "7", channel: .beta, support: .donate, offersDownload: true)
        let viewModel = AboutSettingsViewModel(
            info: info,
            checkForUpdatesUseCase: StubCancelledCheckForUpdatesUseCase(),
            copyTextUseCase: SpyCopyTextUseCase()
        )
        await viewModel.checkForUpdates()
        #expect(viewModel.updateState == .idle)
    }

    @Test("version text adds the beta suffix only for beta builds")
    func versionText() {
        let (beta, _) = makeViewModel(result: .success(.upToDate), channel: .beta)
        let (stable, _) = makeViewModel(result: .success(.upToDate), channel: .stable)
        #expect(beta.versionText == "iKona 1.0.0 (7) beta")
        #expect(stable.versionText == "iKona 1.0.0 (7)")
    }

    @Test("copy puts the version and build on the pasteboard")
    func copy() async {
        let spy = SpyCopyTextUseCase()
        let (viewModel, _) = makeViewModel(result: .success(.upToDate), copy: spy)
        await viewModel.copyVersion()
        #expect(await spy.texts == ["iKona 1.0.0 (7) beta"])
        #expect(viewModel.didCopy)
    }
}

private struct StubCancelledCheckForUpdatesUseCase: CheckForUpdatesUseCase {
    func execute(_ command: CheckForUpdatesCommand) async throws -> CheckForUpdatesResult {
        throw CancellationError()
    }
}
