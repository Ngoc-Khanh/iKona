import IKonaApplication
import IKonaDomain
import Observation
import os

/// State and intents of the Island pane in Settings. Does no work until the window calls `observe()`.
@Observable
public final class IslandSettingsViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")

    /// The slider's bounds in seconds, from `IslandPreferences.hoverDelayRange`.
    public static let hoverDelaySecondsRange: ClosedRange<Double> =
        seconds(IslandPreferences.hoverDelayRange.lowerBound) ... seconds(IslandPreferences.hoverDelayRange.upperBound)
    public static let hoverDelayStepSeconds = 0.5

    public private(set) var preferences = IslandPreferences.default
    public private(set) var isLoaded = false
    /// The choices this build can draw, in picker order.
    public let availableAppearances: [IslandAppearance]
    /// Hidden when the build has only Default.
    public var showsAppearancePicker: Bool { availableAppearances.count > 1 }

    /// Whether the picker lists All displays.
    public let offersAllDisplays: Bool

    /// `nil` until the system's list arrives.
    private var connectedDisplays: [ConnectedDisplay]?
    private var draftHoverDelaySeconds: Double?
    private var confirmedPreferences = IslandPreferences.default
    private let observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase
    private let updateIslandPreferencesUseCase: any UpdateIslandPreferencesUseCase
    private let observeConnectedDisplaysUseCase: any ObserveConnectedDisplaysUseCase

    public init(
        observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase,
        updateIslandPreferencesUseCase: any UpdateIslandPreferencesUseCase,
        observeConnectedDisplaysUseCase: any ObserveConnectedDisplaysUseCase,
        availableAppearances: [IslandAppearance],
        offersAllDisplays: Bool = true
    ) {
        self.observeIslandPreferencesUseCase = observeIslandPreferencesUseCase
        self.updateIslandPreferencesUseCase = updateIslandPreferencesUseCase
        self.observeConnectedDisplaysUseCase = observeConnectedDisplaysUseCase
        self.availableAppearances = availableAppearances
        self.offersAllDisplays = offersAllDisplays
    }

    /// The displays the picker lists by name, with a chosen one that is not connected last.
    public var listedDisplays: [ConnectedDisplay] {
        let connected = connectedDisplays ?? []
        guard case .specific(let display) = selectedDisplay, !connected.contains(display) else { return connected }
        return connected + [display]
    }

    /// The saved choice, under the name the display has now. All displays reads as Automatic in a build
    /// without it, which is how the island then behaves.
    public var selectedDisplay: IslandDisplay {
        if preferences.display == .all, !offersAllDisplays { return .automatic }
        guard case .specific(let display) = preferences.display,
              let connected = connectedDisplays?.first(where: { $0.id == display.id }) else { return preferences.display }
        return .specific(connected)
    }

    /// Whether the chosen display is unplugged, so the island uses Automatic.
    public var isSelectedDisplayMissing: Bool {
        guard case .specific(let display) = preferences.display, let connectedDisplays else { return false }
        return !connectedDisplays.contains { $0.id == display.id }
    }

    public var hoverDelaySeconds: Double {
        draftHoverDelaySeconds ?? Self.seconds(preferences.hoverDelay)
    }

    /// Follows the stored preferences and the displays until the calling task is cancelled.
    public func observe() async {
        await withDiscardingTaskGroup { group in
            group.addTask { await self.observePreferences() }
            group.addTask { await self.observeDisplays() }
        }
    }

    private func observeDisplays() async {
        do {
            for await displays in try await observeConnectedDisplaysUseCase.execute().displays {
                connectedDisplays = displays
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing displays failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observePreferences() async {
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

    /// Clamps to the allowed range and snaps to `hoverDelayStepSeconds`.
    public func setHoverDelay(seconds: Double) async {
        guard isLoaded else { return }
        let range = Self.hoverDelaySecondsRange
        let clamped = min(max(seconds, range.lowerBound), range.upperBound)
        let snapped = (clamped / Self.hoverDelayStepSeconds).rounded() * Self.hoverDelayStepSeconds
        var preferences = preferences
        preferences.hoverDelay = .milliseconds(Int((snapped * 1_000).rounded()))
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
