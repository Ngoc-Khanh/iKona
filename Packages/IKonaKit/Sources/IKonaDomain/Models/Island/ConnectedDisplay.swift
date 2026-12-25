/// A display as the system knows it, plugged in or remembered from when it was.
public struct ConnectedDisplay: Sendable, Hashable, Identifiable {
    /// Stays the same when the display is unplugged and plugged in again.
    public let id: String
    /// The name System Settings gives it.
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}
