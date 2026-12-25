import IKonaDomain

/// Displays the test connects, and the one its pointer is on.
public actor FakeConnectedDisplaySource: ConnectedDisplaySource {
    private var connected: [ConnectedDisplay]
    private var pointerDisplay: ConnectedDisplay.ID?
    private var continuations: [AsyncStream<[ConnectedDisplay]>.Continuation] = []

    public init(_ connected: [ConnectedDisplay] = [], pointerOn pointerDisplay: ConnectedDisplay.ID? = nil) {
        self.connected = connected
        self.pointerDisplay = pointerDisplay
    }

    public func displays() -> AsyncStream<[ConnectedDisplay]> {
        let (stream, continuation) = AsyncStream.makeStream(of: [ConnectedDisplay].self)
        continuations.append(continuation)
        continuation.yield(connected)
        return stream
    }

    public func displayWithPointer() -> ConnectedDisplay.ID? { pointerDisplay }

    public func connect(_ displays: [ConnectedDisplay]) {
        connected = displays
        continuations.forEach { $0.yield(displays) }
    }

    public func movePointer(to displayID: ConnectedDisplay.ID?) { pointerDisplay = displayID }
}
