/// Lists the displays plugged into the Mac.
public protocol ConnectedDisplaySource: Sendable {
    /// The displays now, the one with the menu bar first, then every change. Each call returns a new stream.
    func displays() async -> AsyncStream<[ConnectedDisplay]>

    /// The `ConnectedDisplay.id` of the display the pointer is on now, or `nil` when it is on none.
    func displayWithPointer() async -> ConnectedDisplay.ID?
}
