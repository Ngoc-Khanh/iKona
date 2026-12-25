import Foundation

/// The pictures of Claude's mascot, as the bytes of image files loaded at run time.
/// Each is `nil` when unavailable.
public struct ClaudeMascotArtwork: Sendable, Equatable {
    public let still: Data?
    public let dancing: Data?
    public let typing: Data?
    public let waving: Data?

    public init(still: Data? = nil, dancing: Data? = nil, typing: Data? = nil, waving: Data? = nil) {
        self.still = still
        self.dancing = dancing
        self.typing = typing
        self.waving = waving
    }
}
