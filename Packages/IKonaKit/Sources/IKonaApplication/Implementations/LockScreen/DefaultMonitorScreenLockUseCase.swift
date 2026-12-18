import Foundation
import IKonaDomain

public struct DefaultMonitorScreenLockUseCase: MonitorScreenLockUseCase {
    /// How long the island keeps the opened lock on screen after unlocking before it leaves.
    public static let unlockHold: Duration = .milliseconds(1_200)
    public static let activityID = "lockScreen.indicator"

    private let screenLockSource: any ScreenLockSource
    private let lockScreenPresenter: any IslandLockScreenPresenter
    private let preferencesRepository: any LockScreenPreferencesRepository
    private let store: LockScreenStore
    private let timeProvider: any TimeProvider
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        screenLockSource: any ScreenLockSource,
        lockScreenPresenter: any IslandLockScreenPresenter,
        preferencesRepository: any LockScreenPreferencesRepository,
        store: LockScreenStore,
        timeProvider: any TimeProvider,
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.screenLockSource = screenLockSource
        self.lockScreenPresenter = lockScreenPresenter
        self.preferencesRepository = preferencesRepository
        self.store = store
        self.timeProvider = timeProvider
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    public func execute(_ command: Void) async throws {
        var preferences = await preferencesRepository.load()
        let preferencesStream = await preferencesRepository.changes()
        let lockStream = await screenLockSource.lockStates()
        var isLocked = false
        var isShown = false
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

        func startTimer() {
            cancelTimer()
            let token = timerToken
            let timeProvider = timeProvider
            timerTask = Task {
                do {
                    try await timeProvider.sleep(for: Self.unlockHold)
                    continuation.yield(.expired(token))
                } catch {}
            }
        }

        func show() async {
            cancelTimer()
            if !isShown {
                // Without a way above the lock screen the icon would never be seen, so nothing is shown.
                guard await lockScreenPresenter.showOnLockScreen() else { return }
                isShown = true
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
        }

        func hide() async {
            cancelTimer()
            guard isShown else { return }
            isShown = false
            try? await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: Self.activityID))
            await lockScreenPresenter.removeFromLockScreen()
        }

        do {
            try await withTaskCancellationHandler {
                for await event in events {
                    try Task.checkCancellation()
                    switch event {
                    case .preferences(let value):
                        preferences = value
                        if !value.isEnabled {
                            await hide()
                        } else if isLocked {
                            await show()
                        }
                    case .lockState(.locked):
                        isLocked = true
                        if preferences.isEnabled { await show() }
                    case .lockState(.unlocked):
                        isLocked = false
                        guard isShown else { continue }
                        // The lock opens first; the island leaves once the unlock has had time to be seen.
                        await store.update(.unlocked)
                        startTimer()
                    case .expired(let token):
                        guard token == timerToken, !isLocked else { continue }
                        await hide()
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

    private enum Event: Sendable {
        case preferences(LockScreenPreferences)
        case lockState(ScreenLockState)
        case expired(UInt64)
    }
}
