import IKonaApplication
import Observation
import os

/// State and intents of the menu bar shell.
@Observable
public final class MenuBarViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "MenuBar")

    /// The app version, such as "1.0.0", or `nil` when unknown. The build number is left out: it does not
    /// tell releases apart.
    public let versionText: String?

    private let showDemoIslandActivityUseCase: (any ShowDemoIslandActivityUseCase)?

    public init(
        showDemoIslandActivityUseCase: (any ShowDemoIslandActivityUseCase)?,
        appVersion: String? = nil
    ) {
        versionText = appVersion.flatMap { $0.isEmpty ? nil : $0 }
        self.showDemoIslandActivityUseCase = showDemoIslandActivityUseCase
    }

    /// Requests the demo activity from the menu.
    public func showDemoActivity() async {
        do {
            try await showDemoIslandActivityUseCase?.execute()
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Showing demo island activity failed: \(String(describing: error), privacy: .public)")
        }
    }
}
