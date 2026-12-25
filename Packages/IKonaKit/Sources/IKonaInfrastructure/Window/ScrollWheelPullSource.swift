import AppKit
import IKonaDomain

/// Reads two-finger scrolls, wheel turns and wheel clicks over the open island. The events reach the app because the
/// panel takes them; no permission is needed.
@MainActor
public final class ScrollWheelPullSource: IslandPullSource {
    /// How long the wheel must rest before the turn counts as let go.
    private static let wheelRest = Duration.milliseconds(260)
    /// The wheel's own button, the third after left and right.
    private static let wheelButton = 2

    private weak var island: IslandWindowController?
    private var gesture = IslandScrollGesture()
    private var monitor: Any?
    private var wheelRest: Task<Void, Never>?
    private var continuations: [Int: AsyncStream<IslandPullInput>.Continuation] = [:]
    private var nextID = 0

    public init(island: IslandWindowController) {
        self.island = island
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel, .otherMouseDown]) { [weak self] event in
            guard let self else { return event }
            let isHandled = event.type == .scrollWheel ? self.handle(event) : self.click(event)
            return isHandled ? nil : event
        }
    }

    isolated deinit {
        if let monitor { NSEvent.removeMonitor(monitor) }
        wheelRest?.cancel()
        continuations.values.forEach { $0.finish() }
    }

    public func pullInputs() async -> AsyncStream<IslandPullInput> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandPullInput.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.continuations[id] = nil }
        }
        return stream
    }

    private func handle(_ event: NSEvent) -> Bool {
        guard let phase = IslandScrollGesture.Phase(event) else { return false }
        let isOverIsland = isOverOpenIsland(event)
        let response = gesture.handle(.init(
            phase: phase, deltaX: event.scrollingDeltaX, deltaY: event.scrollingDeltaY,
            isPrecise: event.hasPreciseScrollingDeltas, isOverIsland: isOverIsland,
            listCanScroll: isOverIsland && listCanScroll(under: event)
        ))
        publish(response.inputs)
        if response.awaitsWheelRest { waitForWheelRest() }
        return response.isConsumed
    }

    private func click(_ event: NSEvent) -> Bool {
        guard event.buttonNumber == Self.wheelButton, isOverOpenIsland(event) else { return false }
        publish([.clicked])
        return true
    }

    private func isOverOpenIsland(_ event: NSEvent) -> Bool {
        island.map { $0.mode == .expanded && !$0.isOnLockScreen && event.window === $0.panel } ?? false
    }

    private func waitForWheelRest() {
        wheelRest?.cancel()
        wheelRest = Task { [weak self] in
            guard (try? await Task.sleep(for: Self.wheelRest)) != nil, let self else { return }
            publish(gesture.wheelDidRest())
        }
    }

    private func publish(_ inputs: [IslandPullInput]) {
        for input in inputs { continuations.values.forEach { $0.yield(input) } }
    }

    /// SwiftUI's scroll views are `NSScrollView`s in the hosting view.
    private func listCanScroll(under event: NSEvent) -> Bool {
        guard event.scrollingDeltaY != 0, let content = event.window?.contentView else { return false }
        var view = content.hitTest(content.superview?.convert(event.locationInWindow, from: nil) ?? event.locationInWindow)
        while let current = view {
            if let list = current as? NSScrollView, let document = list.documentView {
                let insets = list.contentInsets
                var visible = list.contentView.bounds
                visible.origin.y += insets.top
                visible.size.height -= insets.top + insets.bottom
                return IslandScrollGesture.canScroll(visible: visible, document: document.frame,
                                                     isFlipped: list.contentView.isFlipped, deltaY: event.scrollingDeltaY)
            }
            view = current.superview
        }
        return false
    }
}

private extension IslandScrollGesture.Phase {
    /// `nil` for an event that only says fingers rest on the trackpad.
    init?(_ event: NSEvent) {
        if !event.momentumPhase.isEmpty { self = .momentum }
        else if event.phase.contains(.began) { self = .began }
        else if event.phase.contains(.changed) || event.phase.contains(.stationary) { self = .changed }
        else if event.phase.contains(.ended) { self = .ended }
        else if event.phase.contains(.cancelled) { self = .cancelled }
        else if event.phase.isEmpty { self = .wheel }
        else { return nil }
    }
}
