import Foundation

/// Encoded cover art (JPEG or PNG) and an identity that changes with the image.
public struct Artwork: Sendable, Equatable {
    public let id: String
    public let data: Data

    public init(id: String, data: Data) {
        self.id = id
        self.data = data
    }
}
