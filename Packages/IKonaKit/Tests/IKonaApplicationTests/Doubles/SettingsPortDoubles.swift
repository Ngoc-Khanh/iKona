import IKonaDomain

/// A login item whose status follows `setEnabled`, unless the test sets `statusAfterEnabling`
/// or makes updates fail.
actor FakeLoginItemService: LoginItemService {
    private(set) var currentStatus: LoginItemStatus
    private(set) var openCount = 0
    var statusAfterEnabling = LoginItemStatus.enabled
    var failsUpdates = false

    init(status: LoginItemStatus = .disabled) {
        currentStatus = status
    }

    func status() -> LoginItemStatus { currentStatus }

    func setEnabled(_ isEnabled: Bool) throws {
        if failsUpdates { throw AppSettingsError.loginItemUpdateFailed }
        currentStatus = isEnabled ? statusAfterEnabling : .disabled
    }

    func openSystemSettings() { openCount += 1 }

    func configure(statusAfterEnabling: LoginItemStatus = .enabled, failsUpdates: Bool = false) {
        self.statusAfterEnabling = statusAfterEnabling
        self.failsUpdates = failsUpdates
    }
}

actor FakeAppLanguageRepository: AppLanguageRepository {
    private(set) var language: AppLanguage

    init(language: AppLanguage = .system) { self.language = language }

    func load() -> AppLanguage { language }
    func save(_ language: AppLanguage) { self.language = language }
}

actor SpyAppRelauncher: AppRelauncher {
    private(set) var callCount = 0
    private let fails: Bool

    init(fails: Bool = false) { self.fails = fails }

    func relaunch() throws {
        callCount += 1
        if fails { throw AppSettingsError.relaunchFailed }
    }
}
