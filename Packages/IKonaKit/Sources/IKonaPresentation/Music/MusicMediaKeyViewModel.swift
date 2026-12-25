import IKonaApplication
import IKonaDomain
import Observation
import os

/// A media key shown on the compact island, until `MusicMediaKeyViewModel.endFeedback(id:)`.
public nonisolated struct MusicMediaKeyFeedback: Equatable, Sendable {
    public let key: MediaKey
    /// Tells presses of the same key apart, so a late end never hides a newer press.
    public let id: Int
}

/// The keyboard's ⏮ and ⏭ on the compact island: each press briefly reveals a badge on that side.
@Observable
public final class MusicMediaKeyViewModel {
    /// How long a press stays shown, including its entrance, before the badge rejoins the edge: the
    /// Droplet badge rests still for about 1.5 s after its 0.54 s entrance.
    public static let feedbackDuration = Duration.milliseconds(2_040)

    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")

    public private(set) var feedback: MusicMediaKeyFeedback?
    /// Whether Settings shows media keys on the compact island.
    public private(set) var showsMediaKeys = MusicPreferences.default.showsMediaKeys
    public private(set) var mediaKeyStyle = MusicPreferences.default.mediaKeyStyle
    private var lastFeedbackID = 0
    /// Whether the track peek is open, so Classic feedback stays with it; see `holdFeedbackOpen(_:)`.
    private var isHeldOpen = false

    private let observeMediaKeysUseCase: any ObserveMediaKeysUseCase
    private let observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase

    public init(
        observeMediaKeysUseCase: any ObserveMediaKeysUseCase,
        observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase
    ) {
        self.observeMediaKeysUseCase = observeMediaKeysUseCase
        self.observeMusicPreferencesUseCase = observeMusicPreferencesUseCase
    }

    /// Follows key presses and the music preferences until the calling task is cancelled. Run it from
    /// `.task`.
    public func observe() async {
        async let preferences: Void = observePreferences()
        await observePresses()
        await preferences
    }

    /// The press Classic shows, which opens the track peek with it; `nil` with Droplet, whose badge keeps
    /// apart from the peek.
    public var classicFeedback: MusicMediaKeyFeedback? {
        mediaKeyStyle == .classic ? feedback : nil
    }

    /// The press `id` has been shown for `feedbackDuration`: ends it, unless a newer press replaced it or
    /// the track peek holds Classic feedback open.
    public func endFeedback(id: Int) {
        guard feedback?.id == id, !holdsClassicFeedback else { return }
        feedback = nil
    }

    /// While the track peek is open, Classic feedback stays, so the ear and the row below
    /// close together as one block; the peek closing ends it at once.
    public func holdFeedbackOpen(_ isHeld: Bool) {
        let wasHeld = holdsClassicFeedback
        isHeldOpen = isHeld
        if wasHeld, !isHeld { feedback = nil }
    }

    private var holdsClassicFeedback: Bool {
        isHeldOpen && mediaKeyStyle == .classic
    }

    private func observePresses() async {
        do {
            for await key in try await observeMediaKeysUseCase.execute().presses where showsMediaKeys {
                lastFeedbackID += 1
                feedback = MusicMediaKeyFeedback(key: key, id: lastFeedbackID)
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing media keys failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observePreferences() async {
        do {
            for await preferences in try await observeMusicPreferencesUseCase.execute().preferences {
                // A new style ends the shown press, which the old style's timing or hold was ending.
                if !preferences.showsMediaKeys || preferences.mediaKeyStyle != mediaKeyStyle { feedback = nil }
                showsMediaKeys = preferences.showsMediaKeys
                mediaKeyStyle = preferences.mediaKeyStyle
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing music preferences failed: \(String(describing: error), privacy: .public)")
        }
    }
}
