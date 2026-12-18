/// The part of the island under the pointer, by its columns: the content left of the notch, the notch
/// itself, or the content right of it. Without a notch the island splits into two halves.
public enum IslandHoverRegion: Sendable, Equatable {
    case leading
    case center
    case trailing
}
