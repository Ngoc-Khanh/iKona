/// A device the system can play sound through.
public struct AudioOutputDevice: Sendable, Equatable, Hashable, Identifiable {
    /// Stable across launches and reconnections.
    public let id: String
    public let name: String
    public let transport: AudioOutputTransport

    public init(id: String, name: String, transport: AudioOutputTransport) {
        self.id = id
        self.name = name
        self.transport = transport
    }
}
