import Foundation
import IKonaApplication
import IKonaDomain
import Observation
import os

@MainActor
@Observable
public final class MonitorViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Monitor")

    public private(set) var reading: MonitorReading?
    /// The last reading with a CPU value, kept after the session ends for the droplet's badge.
    public private(set) var lastCPUReading: MonitorReading?
    /// Timestamped observations for the charts. Live values always come from `reading`.
    public var history: [MonitorReading] { historyBuffer.rows }
    public private(set) var selectedMetric: MonitorMetric?

    private let openMonitorUseCase: any OpenMonitorUseCase
    private let observeMonitorReadingsUseCase: any ObserveMonitorReadingsUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    private var historyBuffer = MonitorHistory()
    private var sessionID: UInt64?
    private var mode: IslandMode = .hidden
    private var modeRevision: UInt64?
    @ObservationIgnored private var isObserving = false
    @ObservationIgnored private var requested = false
    @ObservationIgnored private var pendingIntents: [Intent] = []
    @ObservationIgnored private var intentTask: Task<Void, Never>?

    public init(openMonitorUseCase: any OpenMonitorUseCase,
                observeMonitorReadingsUseCase: any ObserveMonitorReadingsUseCase,
                dismissIslandActivityUseCase: any DismissIslandActivityUseCase) {
        self.openMonitorUseCase = openMonitorUseCase
        self.observeMonitorReadingsUseCase = observeMonitorReadingsUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    deinit { intentTask?.cancel() }

    /// Menu selection always presents the fixed ID again, including when it is already expanded.
    public func open() { enqueue(.open) }
    public func toggle() { enqueue(.toggle) }
    public func close() { enqueue(.close) }

    public func select(_ metric: MonitorMetric) {
        guard mode == .expanded else { return }
        selectedMetric = metric
    }

    public func back() { selectedMetric = nil }

    /// Run once for the feature's lifetime; the use case starts and stops sampling as visibility changes.
    public func observe() async {
        guard !isObserving else { return }
        isObserving = true
        defer {
            isObserving = false
            clearSession()
        }
        do {
            for await update in try await observeMonitorReadingsUseCase.execute() {
                guard !Task.isCancelled else { break }
                apply(update)
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing readings failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func enqueue(_ intent: Intent) {
        pendingIntents.append(intent)
        guard intentTask == nil else { return }
        let openMonitorUseCase = openMonitorUseCase
        let dismissIslandActivityUseCase = dismissIslandActivityUseCase
        intentTask = Task { [weak self] in
            while !Task.isCancelled, let action = self?.nextAction() {
                do {
                    switch action {
                    case .present:
                        try await openMonitorUseCase.execute()
                        self?.requested = true
                    case .dismiss:
                        try await dismissIslandActivityUseCase.execute(.init(activityID: MonitorIslandActivity.id))
                        self?.requested = false
                    }
                } catch is CancellationError {
                } catch {
                    Self.logger.error("Changing registration failed: \(String(describing: error), privacy: .public)")
                }
            }
            self?.intentTask = nil
        }
    }

    private func nextAction() -> Action? {
        guard !pendingIntents.isEmpty else { return nil }
        switch pendingIntents.removeFirst() {
        case .open: return .present
        case .close: return .dismiss
        case .toggle: return requested ? .dismiss : .present
        }
    }

    private func apply(_ update: MonitorSessionUpdate) {
        switch update {
        case .inactive:
            clearSession()
        case .active(let id, let mode, let reading, let revision):
            if sessionID != id {
                clearSession()
                sessionID = id
            }
            if mode != .expanded || modeRevision != revision { selectedMetric = nil }
            self.mode = mode
            modeRevision = revision
            self.reading = reading
            if let reading, reading.cpu != nil { lastCPUReading = reading }
            if let reading { historyBuffer.record(reading) }
        }
    }

    private func clearSession() {
        sessionID = nil
        mode = .hidden
        modeRevision = nil
        reading = nil
        historyBuffer = MonitorHistory()
        selectedMetric = nil
    }

    private enum Intent {
        case open, close, toggle
    }

    private enum Action {
        case present, dismiss
    }
}
