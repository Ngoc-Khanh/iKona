/// Where the pictures of Claude's mascot come from.
public protocol ClaudeMascotSource: Sendable {
    func artwork() async -> ClaudeMascotArtwork
}
