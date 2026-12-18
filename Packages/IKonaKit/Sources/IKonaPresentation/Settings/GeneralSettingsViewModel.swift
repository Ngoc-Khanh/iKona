import Foundation
import IKonaApplication
import IKonaDomain
import Observation
import os

/// State and intents of the General pane in Settings. Lives as long as the app, so it remembers the
/// language the app launched with across openings of the window.
@Observable
public final class GeneralSettingsViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Settings")

    public private(set) var isRelaunching = false
    public private(set) var isLoaded = false
    public private(set) var isSavingLaunchAtLogin = false
    public private(set) var isSavingLanguage = false
    public private(set) var launchAtLogin = LoginItemStatus.disabled
    public private(set) var language = AppLanguage.system
    /// A message for the last failed action, or `nil`.
    public private(set) var errorMessage: String?

    /// The language read by the first `load()`, which is the one the app launched with.
    private var launchLanguage: AppLanguage?

    private let getLaunchAtLoginUseCase: any GetLaunchAtLoginUseCase
    private let setLaunchAtLoginUseCase: any SetLaunchAtLoginUseCase
    private let openLoginItemsSettingsUseCase: any OpenLoginItemsSettingsUseCase
    private let getAppLanguageUseCase: any GetAppLanguageUseCase
    private let setAppLanguageUseCase: any SetAppLanguageUseCase
    private let relaunchAppUseCase: any RelaunchAppUseCase

    public init(
        getLaunchAtLoginUseCase: any GetLaunchAtLoginUseCase,
        setLaunchAtLoginUseCase: any SetLaunchAtLoginUseCase,
        openLoginItemsSettingsUseCase: any OpenLoginItemsSettingsUseCase,
        getAppLanguageUseCase: any GetAppLanguageUseCase,
        setAppLanguageUseCase: any SetAppLanguageUseCase,
        relaunchAppUseCase: any RelaunchAppUseCase
    ) {
        self.getLaunchAtLoginUseCase = getLaunchAtLoginUseCase
        self.setLaunchAtLoginUseCase = setLaunchAtLoginUseCase
        self.openLoginItemsSettingsUseCase = openLoginItemsSettingsUseCase
        self.getAppLanguageUseCase = getAppLanguageUseCase
        self.setAppLanguageUseCase = setAppLanguageUseCase
        self.relaunchAppUseCase = relaunchAppUseCase
    }

    /// Whether the chosen language differs from the one the app launched with.
    public var needsRelaunch: Bool {
        launchLanguage.map { $0 != language } ?? false
    }

    /// Re-reads the login item status and the language. Run it whenever the pane appears.
    public func load() async {
        do {
            launchAtLogin = try await getLaunchAtLoginUseCase.execute().status
            let current = try await getAppLanguageUseCase.execute().language
            language = current
            if launchLanguage == nil {
                launchLanguage = current
            }
            isLoaded = true
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Loading general settings failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func setLaunchAtLogin(_ isEnabled: Bool) async {
        guard isLoaded, !isSavingLaunchAtLogin else { return }
        isSavingLaunchAtLogin = true
        defer { isSavingLaunchAtLogin = false }
        errorMessage = nil
        do {
            launchAtLogin = try await setLaunchAtLoginUseCase.execute(SetLaunchAtLoginCommand(isEnabled: isEnabled)).status
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Changing launch at login failed: \(String(describing: error), privacy: .public)")
            errorMessage = String(localized: "Couldn't change the login item.", bundle: .module)
        }
    }

    public func openLoginItemsSettings() async {
        do {
            try await openLoginItemsSettingsUseCase.execute()
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Opening login items failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func selectLanguage(_ language: AppLanguage) async {
        guard isLoaded, !isSavingLanguage else { return }
        isSavingLanguage = true
        defer { isSavingLanguage = false }
        do {
            try await setAppLanguageUseCase.execute(SetAppLanguageCommand(language: language))
            self.language = language
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Saving the language failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func relaunch() async {
        guard !isRelaunching else { return }
        isRelaunching = true
        defer { isRelaunching = false }
        errorMessage = nil
        do {
            try await relaunchAppUseCase.execute()
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Relaunching failed: \(String(describing: error), privacy: .public)")
            errorMessage = String(localized: "Couldn't relaunch iKona.", bundle: .module)
        }
    }
}
