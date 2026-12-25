import IKonaDomain
import IKonaApplication
import Observation
import os

/// State and intents for the Claude Usage menu item.
@Observable
public final class ClaudeUsageMenuViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "ClaudeUsage")

    public private(set) var isEnabled = false

    private let observeClaudeUsagePreferencesUseCase: any ObserveClaudeUsagePreferencesUseCase
    private let showClaudeUsageUseCase: any ShowClaudeUsageUseCase

    public init(
        observeClaudeUsagePreferencesUseCase: any ObserveClaudeUsagePreferencesUseCase,
        showClaudeUsageUseCase: any ShowClaudeUsageUseCase
    ) {
        self.observeClaudeUsagePreferencesUseCase = observeClaudeUsagePreferencesUseCase
        self.showClaudeUsageUseCase = showClaudeUsageUseCase
    }

    /// Follows whether Claude Usage is enabled until the calling task is cancelled.
    public func observe() async {
        defer { isEnabled = false }
        do {
            for await preferences in try await observeClaudeUsagePreferencesUseCase.execute().preferences {
                isEnabled = preferences.isEnabled
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing Claude preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Presents the Claude limits on the island.
    public func showClaudeUsage() async {
        guard isEnabled else { return }
        do {
            try await showClaudeUsageUseCase.execute()
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Showing Claude usage failed: \(String(describing: error), privacy: .public)")
        }
    }
}
