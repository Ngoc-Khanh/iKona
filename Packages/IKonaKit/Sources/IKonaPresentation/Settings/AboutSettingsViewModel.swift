import Foundation
import IKonaApplication
import IKonaDomain
import Observation
import os

/// State and intents of the About pane: the build's version and an update check run on request.
@MainActor
@Observable
public final class AboutSettingsViewModel {
    public enum UpdateState: Equatable {
        case idle
        case checking
        case upToDate
        /// `downloadURL` is `nil` when the edition does not offer the public download.
        case available(version: String, pageURL: URL, downloadURL: URL?)
        case failed(message: String)
    }

    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Settings")
    public static var failureMessage: String {
        String(localized: "Couldn't check. Check your connection and try again.", bundle: .module)
    }

    public let info: AboutInfo
    public private(set) var updateState = UpdateState.idle
    public private(set) var didCopy = false

    private let checkForUpdatesUseCase: any CheckForUpdatesUseCase
    private let copyTextUseCase: any CopyTextUseCase

    public init(info: AboutInfo, checkForUpdatesUseCase: any CheckForUpdatesUseCase, copyTextUseCase: any CopyTextUseCase) {
        self.info = info
        self.checkForUpdatesUseCase = checkForUpdatesUseCase
        self.copyTextUseCase = copyTextUseCase
    }

    public func checkForUpdates() async {
        guard updateState != .checking else { return }
        guard let current = AppVersion(info.version) else {
            Self.logger.error("The bundle version \(self.info.version, privacy: .public) is not a version")
            updateState = .failed(message: Self.failureMessage)
            return
        }
        updateState = .checking
        do {
            let command = CheckForUpdatesCommand(currentVersion: current, channel: info.channel)
            switch try await checkForUpdatesUseCase.execute(command) {
            case .upToDate:
                updateState = .upToDate
            case let .available(release):
                updateState = .available(
                    version: release.version.description,
                    pageURL: release.pageURL,
                    downloadURL: info.offersDownload ? release.downloadURL ?? release.pageURL : nil
                )
            }
        } catch is CancellationError {
            updateState = .idle
        } catch {
            Self.logger.error("Checking for updates failed: \(String(describing: error), privacy: .public)")
            updateState = .failed(message: Self.failureMessage)
        }
    }

    /// The version and build as copied to the pasteboard.
    public var versionText: String {
        let channel = info.channel == .beta ? " beta" : ""
        return "iKona \(info.version) (\(info.build))\(channel)"
    }

    public func copyVersion() async {
        do {
            try await copyTextUseCase.execute(CopyTextCommand(text: versionText))
            didCopy = true
        } catch {
            Self.logger.error("Copying the version failed: \(String(describing: error), privacy: .public)")
        }
    }
}
