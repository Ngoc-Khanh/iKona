/// What is playing: the metadata the player reports.
public struct Track: Sendable, Equatable, Hashable {
    public let title: String
    public let artist: String?
    public let album: String?
    /// `nil` for a live stream or a player that reports no length.
    public let duration: Duration?

    public init(title: String, artist: String?, album: String?, duration: Duration?) {
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
    }
}
