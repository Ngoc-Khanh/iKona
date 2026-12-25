import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("SpotifyCommandLine")
struct SpotifyCommandLineTests {
    @Test("each repeat mode maps to the tool's argument")
    func repeatArguments() {
        #expect(SpotifyCommandLine.arguments(for: .off) == ["repeat", "off"])
        #expect(SpotifyCommandLine.arguments(for: .all) == ["repeat", "context"])
        #expect(SpotifyCommandLine.arguments(for: .one) == ["repeat", "track"])
    }
}
