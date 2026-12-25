import AppKit
import os

/// Follows Mission Control through the Dock's unified log (`UnifiedLogStream`).
///
/// The Dock posts no public notification for Mission Control, but logs each mode change at once (see
/// `MissionControlLogParser`). While Mission Control reads as open, the Dock's full-display overlay is
/// checked every second, so a closing line that never arrives cannot keep the island concealed; the
/// overlay is also read at start and whenever `log` stops, since the log only reports changes.
///
/// The islands of every display share one monitor: `log` runs while at least one of them observes it.
@MainActor
public final class DockLogMissionControlMonitor {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")
    private static let dockBundleIdentifier = "com.apple.dock"
    private static let overlayCheckInterval: Duration = .seconds(1)

    private(set) var isOpen = false
    private var observers: [Int: () -> Void] = [:]
    private var nextObserverID = 0
    private var readTask: Task<Void, Never>?
    private var overlayCheckTask: Task<Void, Never>?

    public init() {}

    isolated deinit {
        stop()
    }

    /// Calls `onChange` on the main actor each time Mission Control opens or closes, until the returned
    /// observer is removed. `isOpen` is current once this returns.
    func addObserver(_ onChange: @escaping () -> Void) -> Int {
        start()
        defer { nextObserverID += 1 }
        observers[nextObserverID] = onChange
        return nextObserverID
    }

    func removeObserver(_ id: Int) {
        observers[id] = nil
        if observers.isEmpty { stop() }
    }

    private func start() {
        guard readTask == nil else { return }
        update(Self.isOverlayShown())
        let events = UnifiedLogStream.events(
            predicate: MissionControlLogParser.predicate,
            label: "Mission Control",
            parse: { MissionControlLogParser.isOpen(after: $0) }
        )
        readTask = Task { [weak self] in
            for await event in events {
                switch event {
                case .value(let isOpen):
                    self?.update(isOpen)
                case .interrupted:
                    // Mission Control may still be open; the overlay check closes it once the overlay leaves.
                    self?.update(Self.isOverlayShown())
                }
            }
        }
    }

    private func stop() {
        readTask?.cancel()
        readTask = nil
        overlayCheckTask?.cancel()
        overlayCheckTask = nil
        isOpen = false
    }

    private func update(_ isOpen: Bool) {
        if isOpen { startOverlayCheck() } else { overlayCheckTask?.cancel(); overlayCheckTask = nil }
        guard isOpen != self.isOpen else { return }
        self.isOpen = isOpen
        observers.values.forEach { $0() }
    }

    private func startOverlayCheck() {
        guard overlayCheckTask == nil else { return }
        overlayCheckTask = Task { [weak self] in
            // Two misses in a row, so the overlay fading in or out does not count.
            var misses = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.overlayCheckInterval)
                guard !Task.isCancelled else { return }
                misses = Self.isOverlayShown() ? 0 : misses + 1
                guard misses >= 2, let self else { continue }
                Self.logger.warning("Mission Control closed without a log line; following the Dock overlay")
                overlayCheckTask = nil
                update(false)
                return
            }
        }
    }

    private static func isOverlayShown() -> Bool {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: dockBundleIdentifier).first
        else { return false }
        return WindowServerWindows.onScreen().showsMissionControlOverlay(
            dockPID: dock.processIdentifier, displays: WindowServerWindows.activeDisplayBounds()
        )
    }
}
