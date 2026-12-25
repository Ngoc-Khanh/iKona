import IKonaDomain
import IKonaApplication
import Observation
import os

/// State and intents of the Claude pane in Settings. Does no work until the window calls `observe()`.
@Observable
public final class ClaudeUsageSettingsViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "ClaudeUsage")

    public private(set) var preferences = ClaudeUsagePreferences.default
    public private(set) var isLoaded = false

    private var confirmedPreferences = ClaudeUsagePreferences.default
    private var error: ClaudeUsageError?
    private let observeClaudeUsagePreferencesUseCase: any ObserveClaudeUsagePreferencesUseCase
    private let updateClaudeUsagePreferencesUseCase: any UpdateClaudeUsagePreferencesUseCase
    private let observeClaudeUsageUseCase: any ObserveClaudeUsageUseCase

    public init(
        observeClaudeUsagePreferencesUseCase: any ObserveClaudeUsagePreferencesUseCase,
        updateClaudeUsagePreferencesUseCase: any UpdateClaudeUsagePreferencesUseCase,
        observeClaudeUsageUseCase: any ObserveClaudeUsageUseCase
    ) {
        self.observeClaudeUsagePreferencesUseCase = observeClaudeUsagePreferencesUseCase
        self.updateClaudeUsagePreferencesUseCase = updateClaudeUsagePreferencesUseCase
        self.observeClaudeUsageUseCase = observeClaudeUsageUseCase
    }

    /// Why the last reading failed, while the feature is on.
    public var errorMessage: String? {
        guard preferences.isEnabled, let error else { return nil }
        return ClaudeUsageFormat.message(error)
    }

    /// What the Settings sidebar says about the feature.
    public var settingsStatus: SettingsPaneStatus? {
        SettingsPaneStatus(isLoaded: isLoaded, isEnabled: preferences.isEnabled)
    }

    /// Follows the preferences and the last reading until the calling task is cancelled.
    public func observe() async {
        async let usage: Void = observeUsage()
        await observePreferences()
        await usage
    }

    public func setEnabled(_ isEnabled: Bool) async {
        await update { $0.isEnabled = isEnabled }
    }

    public func setPinned(_ isPinned: Bool) async {
        await update { $0.isPinned = isPinned }
    }

    private func update(_ change: (inout ClaudeUsagePreferences) -> Void) async {
        guard isLoaded else { return }
        var preferences = preferences
        change(&preferences)
        // Shown at once so the toggle stays responsive; the stream confirms the saved value.
        self.preferences = preferences
        do {
            try await updateClaudeUsagePreferencesUseCase.execute(
                UpdateClaudeUsagePreferencesCommand(preferences: preferences)
            )
        } catch {
            self.preferences = confirmedPreferences
            Self.logger.error("Updating Claude preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observePreferences() async {
        do {
            for await preferences in try await observeClaudeUsagePreferencesUseCase.execute().preferences {
                confirmedPreferences = preferences
                self.preferences = preferences
                isLoaded = true
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing Claude preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observeUsage() async {
        do {
            for await snapshot in try await observeClaudeUsageUseCase.execute().snapshots {
                error = snapshot.error
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing Claude usage failed: \(String(describing: error), privacy: .public)")
        }
    }
}
