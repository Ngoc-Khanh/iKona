import AppKit
import IKonaDomain

/// Reads the displays from `NSScreen`, again each time their arrangement changes.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it nonisolated
/// despite the target's default isolation.
@MainActor
public final class NSScreenConnectedDisplaySource: ConnectedDisplaySource {
    private let current: () -> [ConnectedDisplay]
    private var latest: [ConnectedDisplay] = []
    private var continuations: [Int: AsyncStream<[ConnectedDisplay]>.Continuation] = [:]
    private var nextID = 0
    private var observer: (any NSObjectProtocol)?

    public convenience init() {
        self.init(current: { NSScreen.screens.compactMap(\.connectedDisplay) })
    }

    init(current: @escaping () -> [ConnectedDisplay]) {
        self.current = current
        latest = current()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.update() } }
    }

    isolated deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        continuations.values.forEach { $0.finish() }
    }

    public func displays() async -> AsyncStream<[ConnectedDisplay]> {
        let (stream, continuation) = AsyncStream.makeStream(of: [ConnectedDisplay].self, bufferingPolicy: .bufferingNewest(1))
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { @MainActor in self?.continuations[id] = nil } }
        continuation.yield(latest)
        return stream
    }

    public func displayWithPointer() async -> ConnectedDisplay.ID? {
        let pointer = NSEvent.mouseLocation
        // Counts the top edge, where a pointer pushed against the island rests.
        return NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) }?.connectedDisplay?.id
    }

    private func update() {
        let displays = current()
        guard displays != latest else { return }
        latest = displays
        continuations.values.forEach { $0.yield(displays) }
    }
}
