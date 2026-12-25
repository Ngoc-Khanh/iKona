import Foundation
import IKonaDomain

/// Loads the mascot's pictures from the package bundle without external files or network access. The
/// bundled pictures are 512 px copies of Anthropic's originals: every frame of an animated
/// picture is decoded at full size, so the originals cost more than a second and tens of megabytes at launch.
public actor ClaudeMascotArtworkSource: ClaudeMascotSource {
    public init() {}

    public func artwork() async -> ClaudeMascotArtwork {
        ClaudeMascotArtwork(
            still: data(named: "Clawd-Still", extension: "png"),
            dancing: data(named: "Clawd-Dancing", extension: "png"),
            typing: data(named: "Clawd-Typing", extension: "png"),
            waving: data(named: "Clawd-Waving", extension: "png")
        )
    }

    private func data(named name: String, extension fileExtension: String) -> Data? {
        guard let url = Bundle.module.url(forResource: name, withExtension: fileExtension) else { return nil }
        return try? Data(contentsOf: url)
    }
}
