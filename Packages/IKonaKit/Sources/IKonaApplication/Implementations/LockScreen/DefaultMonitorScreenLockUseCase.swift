import Foundation
import IKonaDomain

public struct DefaultMonitorScreenLockUseCase: MonitorScreenLockUseCase {
    /// How long the island keeps the opened lock on screen after unlocking before it leaves.
    public static let unlockHold: Duration = .milliseconds(1_200)
    /// How long the indicator takes to close before its window goes (`IslandAnimation.lockIndicator`).
    public static let leaveDuration: Duration = .milliseconds(300)
    public static let activityID = "lockScreen.indicator"

    private let screenLockSource: any ScreenLockSource
    private let lockScreenPresenter: any IslandLockScreenPresenter
    private let preferencesRepository: any LockScreenPreferencesRepository
    private let store: LockScreenStore
    private let soundPlayer: any ScreenLockSoundPlayer
    private let timeProvider: any TimeProvider
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        screenLockSource: any ScreenLockSource,
        lockScreenPresenter: any IslandLockScreenPresenter,
        preferencesRepository: any LockScreenPreferencesRepository,
        store: LockScreenStore,
        soundPlayer: any ScreenLockSoundPlayer,
        timeProvider: any TimeProvider,
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.screenLockSource = screenLockSource
        self.lockScreenPresenter = lockScreenPresenter
        self.preferencesRepository = preferencesRepository
        self.store = store
        self.soundPlayer = soundPlayer
        self.timeProvider = timeProvider
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    public func execute(_ command: Void) async throws {
        var preferences = await preferencesRepository.load()
        let preferencesStream = await preferencesRepository.changes()
        let lockStream = await screenLockSource.lockStates()
        // Unknown until the source reports, so a lock that was already there makes no sound.
        var lockState: ScreenLockState?
        var phase = Phase.hidden
        var timerTask: Task<Void, Never>?
        // Identifies the latest timer, so an expiry queued by a timer cancelled after it fired is ignored.
        var timerToken: UInt64 = 0
        let (events, continuation) = AsyncStream.makeStream(of: Event.self)
        let preferencesTask = Task {
            for await value in preferencesStream { continuation.yield(.preferences(value)) }
        }
        let lockTask = Task {
            for await state in lockStream { continuation.yield(.lockState(state)) }
        }

        func cancelTimer() {
            timerTask?.cancel()
            timerTask = nil
            timerToken &+= 1
        }

        func startTimer(_ duration: Duration) {
            cancelTimer()
            let token = timerToken
            let timeProvider = timeProvider
            timerTask = Task {
                do {
                    try await timeProvider.sleep(for: duration)
                    continuation.yield(.expired(token))
                } catch {}
            }
        }

        func show() async {
            cancelTimer()
            if phase == .hidden {
                // Without a way above the lock screen the icon would never be seen, so nothing is shown.
                guard await lockScreenPresenter.showOnLockScreen() else { return }
                await store.update(.locked)
                let activity = IslandActivity(
                    id: Self.activityID,
                    kind: .lockScreen,
                    priority: .critical,
                    startedAt: timeProvider.now
                )
                try? await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
            } else {
                await store.update(.locked)
            }
            phase = .shown
        }

        /// The indicator closes first; `hide()` follows once it is down.
        func leave() async {
            guard phase == .shown else { return }
            phase = .leaving
            await store.update(.hidden)
            startTimer(Self.leaveDuration)
        }

        func hide() async {
            cancelTimer()
            guard phase != .hidden else { return }
            phase = .hidden
            await store.update(.hidden)
            // The desktop island comes back closed on the notch, then opens around what it holds next.
            await lockScreenPresenter.removeFromLockScreen()
            try? await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: Self.activityID))
        }

        do {
            try await withTaskCancellationHandler {
                for await event in events {
                    try Task.checkCancellation()
                    switch event {
                    case .preferences(let value):
                        preferences = value
                        if !value.isEnabled {
                            await leave()
                        } else if lockState == .locked {
                            await show()
                        }
                    case .lockState(let state):
                        guard state != lockState else { continue }
                        let isChange = lockState != nil
                        lockState = state
                        switch state {
                        case .locked:
                            guard preferences.isEnabled else { continue }
                            await show()
                            if isChange, phase == .shown, preferences.playsSounds { await soundPlayer.playLock() }
                        case .unlocked:
                            guard phase == .shown else { continue }
                            // The lock opens first; the island leaves once the unlock has had time to be seen.
                            await store.update(.unlocked)
                            startTimer(Self.unlockHold)
                            if preferences.playsSounds { await soundPlayer.playUnlock() }
                        }
                    case .expired(let token):
                        guard token == timerToken else { continue }
                        if phase == .leaving { await hide() } else { await leave() }
                    }
                }
            } onCancel: {
                continuation.finish()
            }
            try Task.checkCancellation()
        } catch {
            preferencesTask.cancel()
            lockTask.cancel()
            continuation.finish()
            await hide()
            throw error
        }
    }

    private enum Phase {
        case hidden, shown, leaving
    }

    private enum Event: Sendable {
        case preferences(LockScreenPreferences)
        case lockState(ScreenLockState)
        case expired(UInt64)
    }
}
