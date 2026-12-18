import IKonaApplication
import IKonaDomain

actor StubGetLaunchAtLoginUseCase: GetLaunchAtLoginUseCase {
    var status: LoginItemStatus

    init(status: LoginItemStatus = .disabled) {
        self.status = status
    }

    func execute(_ command: Void) async throws -> GetLaunchAtLoginResult {
        GetLaunchAtLoginResult(status: status)
    }
}

actor SpySetLaunchAtLoginUseCase: SetLaunchAtLoginUseCase {
    private(set) var requests: [Bool] = []
    private let resultStatus: LoginItemStatus
    private let fails: Bool

    init(resultStatus: LoginItemStatus = .enabled, fails: Bool = false) {
        self.resultStatus = resultStatus
        self.fails = fails
    }

    func execute(_ command: SetLaunchAtLoginCommand) async throws -> SetLaunchAtLoginResult {
        requests.append(command.isEnabled)
        if fails { throw AppSettingsError.loginItemUpdateFailed }
        return SetLaunchAtLoginResult(status: resultStatus)
    }
}

actor SpyOpenLoginItemsSettingsUseCase: OpenLoginItemsSettingsUseCase {
    private(set) var callCount = 0

    func execute(_ command: Void) async throws {
        callCount += 1
    }
}

actor StubGetAppLanguageUseCase: GetAppLanguageUseCase {
    private var language: AppLanguage

    init(language: AppLanguage = .system) {
        self.language = language
    }

    private var fails = false

    func failReads() { fails = true }

    func set(_ language: AppLanguage) {
        self.language = language
    }

    func execute(_ command: Void) async throws -> GetAppLanguageResult {
        if fails { throw CancellationError() }
        return GetAppLanguageResult(language: language)
    }
}

actor SpySetAppLanguageUseCase: SetAppLanguageUseCase {
    private enum SaveError: Error { case refused }
    private var firstSaveGate: AsyncStream<CheckedContinuation<Void, Never>>.Continuation?

    func suspendFirstSave() -> AsyncStream<CheckedContinuation<Void, Never>> {
        let (stream, continuation) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        firstSaveGate = continuation
        return stream
    }

    private var rejectedLanguage: AppLanguage?

    func reject(_ language: AppLanguage) {
        rejectedLanguage = language
    }

    private(set) var languages: [AppLanguage] = []

    func execute(_ command: SetAppLanguageCommand) async throws {
        languages.append(command.language)
        if let gate = firstSaveGate {
            firstSaveGate = nil
            await withCheckedContinuation { resumeSave in
                gate.yield(resumeSave)
                gate.finish()
            }
        }
        if command.language == rejectedLanguage { throw SaveError.refused }
    }
}

actor SpyRelaunchAppUseCase: RelaunchAppUseCase {
    private(set) var callCount = 0
    private let fails: Bool

    private var nextCallGate: AsyncStream<CheckedContinuation<Void, Never>>.Continuation?

    func suspendNextCall() -> AsyncStream<CheckedContinuation<Void, Never>> {
        let (stream, continuation) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        nextCallGate = continuation
        return stream
    }

    init(fails: Bool = false) {
        self.fails = fails
    }

    func execute(_ command: Void) async throws {
        callCount += 1
        if let gate = nextCallGate {
            nextCallGate = nil
            await withCheckedContinuation { continuation in
                gate.yield(continuation)
                gate.finish()
            }
        }
        if fails { throw AppSettingsError.relaunchFailed }
    }
}

actor SpyCheckForUpdatesUseCase: CheckForUpdatesUseCase {
    private let result: Result<CheckForUpdatesResult, UpdateCheckError>
    private(set) var commands: [CheckForUpdatesCommand] = []

    private var nextCallGate: AsyncStream<CheckedContinuation<Void, Never>>.Continuation?

    init(result: Result<CheckForUpdatesResult, UpdateCheckError>) { self.result = result }

    func suspendNextCall() -> AsyncStream<CheckedContinuation<Void, Never>> {
        let (stream, continuation) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
        nextCallGate = continuation
        return stream
    }

    func execute(_ command: CheckForUpdatesCommand) async throws -> CheckForUpdatesResult {
        commands.append(command)
        if let gate = nextCallGate {
            nextCallGate = nil
            await withCheckedContinuation { resumeCheck in
                gate.yield(resumeCheck)
                gate.finish()
            }
        }
        return try result.get()
    }
}

actor SpyCopyTextUseCase: CopyTextUseCase {
    private(set) var texts: [String] = []
    func execute(_ command: CopyTextCommand) async throws { texts.append(command.text) }
}
