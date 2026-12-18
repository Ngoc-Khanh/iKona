import IKonaApplication
import IKonaDomain
import Observation
import os

/// State and intents of the Island pane in Settings. Does no work until the pane calls `observe()`.
@Observable
public final class IslandSettingsViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")

    /// The slider's bounds in seconds, from `IslandPreferences.hoverDelayRange`.
    public static let hoverDelaySecondsRange: ClosedRange<Double> =
        seconds(IslandPreferences.hoverDelayRange.lowerBound) ... seconds(IslandPreferences.hoverDelayRange.upperBound)
    public static let hoverDelayStepSeconds = 0.1

    public private(set) var preferences = IslandPreferences.default
    public private(set) var isLoaded = false
    /// The choices this build can draw, in picker order.
    public let availableAppearances: [IslandAppearance]
    /// Hidden when the build has only Default.
    public var showsAppearancePicker: Bool { availableAppearances.count > 1 }

    private var draftHoverDelaySeconds: Double?
    private var confirmedPreferences = IslandPreferences.default
    private let observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase
    private let updateIslandPreferencesUseCase: any UpdateIslandPreferencesUseCase

    public init(
        observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase,
        updateIslandPreferencesUseCase: any UpdateIslandPreferencesUseCase,
        availableAppearances: [IslandAppearance]
    ) {
        self.observeIslandPreferencesUseCase = observeIslandPreferencesUseCase
        self.updateIslandPreferencesUseCase = updateIslandPreferencesUseCase
        self.availableAppearances = availableAppearances
    }

    public var hoverDelaySeconds: Double {
        draftHoverDelaySeconds ?? Self.seconds(preferences.hoverDelay)
    }

    /// Follows the stored preferences until the calling task is cancelled. Run it from `.task`.
    public func observe() async {
        do {
            for await preferences in try await observeIslandPreferencesUseCase.execute().preferences {
                confirmedPreferences = preferences
                self.preferences = preferences
                isLoaded = true
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing island preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func setDisplay(_ display: IslandDisplay) async {
        guard isLoaded else { return }
        var preferences = preferences
        preferences.display = display
        await update(preferences)
    }

    public func setExpandsOnHover(_ expandsOnHover: Bool) async {
        guard isLoaded else { return }
        var preferences = preferences
        preferences.expandsOnHover = expandsOnHover
        await update(preferences)
    }

    public func setPlaysHapticFeedback(_ playsHapticFeedback: Bool) async {
        guard isLoaded else { return }
        var preferences = preferences
        preferences.playsHapticFeedback = playsHapticFeedback
        await update(preferences)
    }

    public func setAppearance(_ appearance: IslandAppearance) async {
        guard isLoaded else { return }
        var preferences = preferences
        preferences.appearance = appearance
        await update(preferences)
    }

    public func previewHoverDelay(seconds: Double) {
        draftHoverDelaySeconds = seconds
    }

    public func commitHoverDelay() async {
        guard let seconds = draftHoverDelaySeconds else { return }
        draftHoverDelaySeconds = nil
        await setHoverDelay(seconds: seconds)
    }

    /// Clamps to the allowed range and snaps to 0.1 s steps.
    public func setHoverDelay(seconds: Double) async {
        guard isLoaded else { return }
        let range = Self.hoverDelaySecondsRange
        let clamped = min(max(seconds, range.lowerBound), range.upperBound)
        let tenths = Int((clamped / Self.hoverDelayStepSeconds).rounded())
        var preferences = preferences
        preferences.hoverDelay = .milliseconds(tenths * 100)
        await update(preferences)
    }

    private func update(_ preferences: IslandPreferences) async {
        // Shown at once so the controls stay responsive; the stream confirms the saved value.
        self.preferences = preferences
        do {
            try await updateIslandPreferencesUseCase.execute(UpdateIslandPreferencesCommand(preferences: preferences))
        } catch {
            self.preferences = confirmedPreferences
            Self.logger.error("Updating island preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    private nonisolated static func seconds(_ duration: Duration) -> Double {
        duration / .seconds(1)
    }
}
