import Foundation
import IKonaDomain

public struct DefaultMonitorBatteryUseCase: MonitorBatteryUseCase {
    private let powerSourceMonitor: any PowerSourceMonitor
    private let alertSoundPlayer: any BatteryAlertSoundPlayer
    private let preferencesRepository: any BatteryPreferencesRepository
    private let store: BatteryNotificationStore
    private let timeProvider: any TimeProvider
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        powerSourceMonitor: any PowerSourceMonitor,
        alertSoundPlayer: any BatteryAlertSoundPlayer,
        preferencesRepository: any BatteryPreferencesRepository,
        store: BatteryNotificationStore,
        timeProvider: any TimeProvider,
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.powerSourceMonitor = powerSourceMonitor
        self.alertSoundPlayer = alertSoundPlayer
        self.preferencesRepository = preferencesRepository
        self.store = store
        self.timeProvider = timeProvider
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    public func execute(_ command: Void) async throws {
        let (events, continuation) = AsyncStream.makeStream(of: Event.self)
        var preferences = await preferencesRepository.load()
        let preferenceChanges = await preferencesRepository.changes()
        let statusChanges = await powerSourceMonitor.statusChanges()
        let producers = [
            Task {
                for await value in preferenceChanges { continuation.yield(.preferences(value)) }
            },
            // The power source ending ends the monitor, like the other feature monitors.
            Task {
                for await status in statusChanges { continuation.yield(.status(status)) }
                continuation.finish()
            },
        ]

        var previous: BatteryStatus?
        var hasPassedThreshold = false
        var current: BatteryNotificationSnapshot?
        var timer: Task<Void, Never>?

        func show(_ kind: BatteryNoticeKind, status: BatteryStatus) async {
            let replaced = current
            let next = await store.begin(kind: kind, status: status)
            current = next
            let activity = IslandActivity(id: next.activityID, kind: .battery, priority: .high, startedAt: timeProvider.now)
            try? await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
            if let replaced {
                try? await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: replaced.activityID))
            }
            if kind == .lowBattery, preferences.playsSoundOnLowBattery {
                await alertSoundPlayer.playLowBatteryAlert()
            }
            timer?.cancel()
            let generation = next.generation, duration = preferences.displayDuration, timeProvider = timeProvider
            timer = Task {
                do {
                    try await timeProvider.sleep(for: duration)
                    continuation.yield(.expired(generation))
                } catch {}
            }
        }

        func removeCurrent() async {
            timer?.cancel()
            timer = nil
            guard let shown = current else { return }
            current = nil
            await store.clear(generation: shown.generation)
            try? await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: shown.activityID))
        }

        func stop() async {
            producers.forEach { $0.cancel() }
            continuation.finish()
            for producer in producers { await producer.value }
            await removeCurrent()
        }

        do {
            for await event in events {
                try Task.checkCancellation()
                switch event {
                case .preferences(let value):
                    preferences = value
                    if !value.isEnabled { await removeCurrent() }

                case .status(let status):
                    let outcome = BatteryNoticeDetector.evaluate(
                        previous: previous,
                        current: status,
                        preferences: preferences,
                        hasPassedThreshold: hasPassedThreshold
                    )
                    previous = status
                    hasPassedThreshold = outcome.hasPassedThreshold
                    if let notice = outcome.notice {
                        await show(notice, status: status)
                    } else if let shown = current {
                        await store.update(status, generation: shown.generation)
                    }

                case .expired(let generation):
                    // The notice stays filled while the pointer holds it open; the next notice replaces it
                    // and stopping clears it.
                    guard let shown = current, shown.generation == generation else { continue }
                    timer = nil
                    try? await dismissIslandActivityUseCase.execute(
                        DismissIslandActivityCommand(activityID: shown.activityID, waitsForPointerExit: true)
                    )
                }
            }
            try Task.checkCancellation()
        } catch {
            await stop()
            throw error
        }
        await stop()
    }

    private enum Event: Sendable {
        case status(BatteryStatus)
        case preferences(BatteryPreferences)
        case expired(UInt64)
    }
}
