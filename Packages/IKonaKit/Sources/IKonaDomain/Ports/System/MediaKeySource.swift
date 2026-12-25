/// The keyboard's media keys, seen without taking them from the playing app. Seeing keys pressed in
/// other apps needs the user's Accessibility permission. Implemented in IKonaInfrastructure.
public protocol MediaKeySource: Sendable {
    /// One element per press of a media key, while access is granted. Each call returns a new stream.
    func mediaKeyPresses() async -> AsyncStream<MediaKey>

    /// Whether access is granted, first the current answer, then every change. Each call returns a new
    /// stream.
    func accessChanges() async -> AsyncStream<Bool>

    /// Asks the user for access: the system's prompt and the Accessibility list in System Settings.
    func requestAccess() async
}
