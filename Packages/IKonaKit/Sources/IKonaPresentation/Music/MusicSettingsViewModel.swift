import IKonaApplication
import IKonaDomain
import Observation
import os

/// State and intents of the Music pane in Settings. Does no work until the window calls `observe()`.
@Observable
public final class MusicSettingsViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")

    public private(set) var preferences = MusicPreferences.default
    public private(set) var isLoaded = false
    /// Whether iKona may see media keys pressed in other apps; `nil` until the system answers.
    public private(set) var isMediaKeyAccessGranted: Bool?

    private var confirmedPreferences = MusicPreferences.default
    private let observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase
    private let updateMusicPreferencesUseCase: any UpdateMusicPreferencesUseCase
    private let observeMediaKeyAccessUseCase: any ObserveMediaKeyAccessUseCase
    private let requestMediaKeyAccessUseCase: any RequestMediaKeyAccessUseCase

    public init(
        observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase,
        updateMusicPreferencesUseCase: any UpdateMusicPreferencesUseCase,
        observeMediaKeyAccessUseCase: any ObserveMediaKeyAccessUseCase,
        requestMediaKeyAccessUseCase: any RequestMediaKeyAccessUseCase
    ) {
        self.observeMusicPreferencesUseCase = observeMusicPreferencesUseCase
        self.updateMusicPreferencesUseCase = updateMusicPreferencesUseCase
        self.observeMediaKeyAccessUseCase = observeMediaKeyAccessUseCase
        self.requestMediaKeyAccessUseCase = requestMediaKeyAccessUseCase
    }

    /// Whether the media keys are shown and macOS does not let iKona see them; `false` until known.
    public var needsMediaKeyAccess: Bool {
        preferences.showsMediaKeys && isMediaKeyAccessGranted == false
    }

    /// What the Settings sidebar says about the feature, which has no switch of its own.
    public var settingsStatus: SettingsPaneStatus? {
        SettingsPaneStatus(isLoaded: isLoaded, isEnabled: true, needsAccess: needsMediaKeyAccess)
    }

    /// Follows the stored preferences and the media key access until the calling task is cancelled.
    public func observe() async {
        async let access: Void = observeMediaKeyAccess()
        await observePreferences()
        await access
    }

    private func observePreferences() async {
        do {
            for await preferences in try await observeMusicPreferencesUseCase.execute().preferences {
                confirmedPreferences = preferences
                self.preferences = preferences
                isLoaded = true
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing music preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observeMediaKeyAccess() async {
        do {
            for await isGranted in try await observeMediaKeyAccessUseCase.execute().isGranted {
                isMediaKeyAccessGranted = isGranted
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing media key access failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// The whole seconds Settings offers for the peek duration.
    public static let quickPeekSecondsRange = seconds(MusicQuickPeek.durationRange.lowerBound)
        ... seconds(MusicQuickPeek.durationRange.upperBound)

    public var quickPeekSeconds: Int {
        Self.seconds(preferences.quickPeek.duration)
    }

    /// The accessories to choose from.
    public static let accessories = MusicAccessory.offered

    /// The choice shown; an accessory no longer offered shows as none.
    public var selectedAccessory: MusicAccessory {
        Self.accessories.contains(preferences.accessory) ? preferences.accessory : .none
    }

    public func setAccessory(_ accessory: MusicAccessory) async {
        var preferences = preferences
        preferences.accessory = accessory
        await update(preferences)
    }

    public func setQuickPeekEnabled(_ isEnabled: Bool) async {
        var preferences = preferences
        preferences.quickPeek.isEnabled = isEnabled
        await update(preferences)
    }

    public func setQuickPeekShowsOnTrackChange(_ showsOnTrackChange: Bool) async {
        var preferences = preferences
        preferences.quickPeek.showsOnTrackChange = showsOnTrackChange
        await update(preferences)
    }

    /// Clamped to `quickPeekSecondsRange`.
    public func setQuickPeekDuration(seconds: Int) async {
        let range = Self.quickPeekSecondsRange
        var preferences = preferences
        preferences.quickPeek.duration = .seconds(min(max(seconds, range.lowerBound), range.upperBound))
        await update(preferences)
    }

    public func setFollowsAudio(_ followsAudio: Bool) async {
        var preferences = preferences
        preferences.followsAudio = followsAudio
        await update(preferences)
    }

    public func setShowsMediaKeys(_ showsMediaKeys: Bool) async {
        var preferences = preferences
        preferences.showsMediaKeys = showsMediaKeys
        await update(preferences)
    }

    public func setMediaKeyStyle(_ style: MusicMediaKeyStyle) async {
        var preferences = preferences
        preferences.mediaKeyStyle = style
        await update(preferences)
    }

    /// Shows the system's prompt and the Accessibility list; the answer arrives through `observe()`.
    public func requestMediaKeyAccess() async {
        do {
            try await requestMediaKeyAccessUseCase.execute()
        } catch {
            Self.logger.error("Requesting media key access failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func update(_ preferences: MusicPreferences) async {
        guard isLoaded else { return }
        // Shown at once so the controls stay responsive; the stream confirms the saved value.
        self.preferences = preferences
        do {
            try await updateMusicPreferencesUseCase.execute(UpdateMusicPreferencesCommand(preferences: preferences))
        } catch {
            self.preferences = confirmedPreferences
            Self.logger.error("Updating music preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    private nonisolated static func seconds(_ duration: Duration) -> Int {
        Int(duration.components.seconds)
    }
}
