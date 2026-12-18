 import Foundation
import IKonaDomain

extension Track {
    /// Whether `other` is the same song, ignoring details a player fills in later, like the duration.
    /// Title and artist only, and a missing artist matches any: the artist and the album may arrive a
    /// moment after the title.
    func isSameSong(as other: Track?) -> Bool {
        guard let other, title == other.title else { return false }
        guard let artist = artist.nonEmpty, let otherArtist = other.artist.nonEmpty else { return true }
        return artist == otherArtist
    }
}

private extension String? {
    /// The string, or `nil` when it is missing or blank.
    var nonEmpty: String? {
        self.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
    }
}
