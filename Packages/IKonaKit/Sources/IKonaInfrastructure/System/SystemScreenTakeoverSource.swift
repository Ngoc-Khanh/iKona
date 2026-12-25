import AppKit
import IKonaDomain

/// Reports Mission Control (through `DockLogMissionControlMonitor`) and an Entire Screen full-screen app
/// on the island's display (through `CGSDisplaySpaces` and the on-screen windows).
///
/// A full-screen Space holds one app in Entire Screen or two in Split View; only one window spanning the
/// display's width counts, so Split View, maximized and Fill windows leave the island alone. While the
/// screen is locked nothing is reported, so the island can still show on the lock screen. Marked
/// `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it nonisolated
/// despite the target's default isolation.
@MainActor
public final class SystemScreenTakeoverSource: ScreenTakeoverSource {
    /// When the windows are read again after a Space change, since a full-screen window can reach the
    /// screen after the change is announced.
    static let fullScreenRechecks: [Duration] = [.zero, .milliseconds(400), .seconds(1)]

    private let screenLockSource: any ScreenLockSource
    private let islandDisplay: () -> CGDirectDisplayID?
    private let displaySpaces = CGSDisplaySpaces()
    private let missionControl: DockLogMissionControlMonitor
    private var missionControlObserver: Int?
    private var continuations: [Int: AsyncStream<ScreenTakeover>.Continuation] = [:]
    private var nextID = 0
    private var observers: [(NotificationCenter, any NSObjectProtocol)] = []
    private var lockTask: Task<Void, Never>?
    private var recheckTask: Task<Void, Never>?
    private var isLocked = false
    /// Nothing is reported until the lock state is known, so starting on the lock screen conceals nothing.
    private var hasLockState = false
    private var isFullScreenAppShown = false
    private var latest = ScreenTakeover.none

    /// - Parameters:
    ///   - missionControl: shared by the islands of every display.
    ///   - islandDisplay: the display the island is on, or `nil` when it has none.
    public init(screenLockSource: any ScreenLockSource, missionControl: DockLogMissionControlMonitor,
                islandDisplay: @escaping () -> CGDirectDisplayID?) {
        self.screenLockSource = screenLockSource
        self.missionControl = missionControl
        self.islandDisplay = islandDisplay
    }

    isolated deinit {
        stop()
        continuations.values.forEach { $0.finish() }
    }

    public func takeovers() async -> AsyncStream<ScreenTakeover> {
        let (stream, continuation) = AsyncStream.makeStream(of: ScreenTakeover.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { @MainActor in self?.remove(id) } }
        if observers.isEmpty { start() }
        continuation.yield(latest)
        return stream
    }

    /// What the island makes way for; nothing while the screen is locked.
    static func takeover(isLocked: Bool, isMissionControlOpen: Bool, isFullScreenAppShown: Bool) -> ScreenTakeover {
        guard !isLocked else { return .none }
        return ScreenTakeover(isMissionControlOpen: isMissionControlOpen, isFullScreenAppShown: isFullScreenAppShown)
    }

    private func start() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        observers = [
            (workspaceCenter, workspaceCenter.addObserver(
                forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
            ) { [weak self] _ in MainActor.assumeIsolated { self?.scheduleFullScreenChecks() } }),
            (NotificationCenter.default, NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
            ) { [weak self] _ in MainActor.assumeIsolated { self?.scheduleFullScreenChecks() } }),
        ]
        lockTask = Task { [weak self, screenLockSource] in
            for await state in await screenLockSource.lockStates() {
                guard let self else { return }
                isLocked = state == .locked
                hasLockState = true
                publish()
            }
        }
        missionControlObserver = missionControl.addObserver { [weak self] in self?.publish() }
        checkFullScreen()
    }

    private func stop() {
        observers.forEach { center, observer in center.removeObserver(observer) }
        observers = []
        lockTask?.cancel()
        lockTask = nil
        recheckTask?.cancel()
        recheckTask = nil
        if let missionControlObserver { missionControl.removeObserver(missionControlObserver) }
        missionControlObserver = nil
        hasLockState = false
        isFullScreenAppShown = false
        latest = .none
    }

    private func scheduleFullScreenChecks() {
        recheckTask?.cancel()
        recheckTask = Task { [weak self] in
            var elapsed = Duration.zero
            for moment in Self.fullScreenRechecks {
                try? await Task.sleep(for: moment - elapsed)
                elapsed = moment
                guard !Task.isCancelled else { return }
                self?.checkFullScreen()
            }
        }
    }

    private func checkFullScreen() {
        isFullScreenAppShown = islandDisplay().map { display in
            displaySpaces.showsFullScreenSpace(on: display)
                && WindowServerWindows.onScreen().hasWindowSpanning(CGDisplayBounds(display))
        } ?? false
        publish()
    }

    private func publish() {
        guard hasLockState else { return }
        let takeover = Self.takeover(
            isLocked: isLocked,
            isMissionControlOpen: missionControl.isOpen,
            isFullScreenAppShown: isFullScreenAppShown
        )
        guard takeover != latest else { return }
        latest = takeover
        continuations.values.forEach { $0.yield(takeover) }
    }

    private func remove(_ id: Int) {
        continuations[id] = nil
        if continuations.isEmpty { stop() }
    }
}
