import AppKit
import IKonaPresentation
import Testing

@MainActor
@Suite("ClaudeUsageSettingsView icon")
struct ClaudeUsageSettingsIconTests {
    @Test("the sidebar tile finds the mascot in the bundle the icon names")
    func mascotLoads() throws {
        guard case .image(let resource) = ClaudeUsageSettingsView.icon else {
            Issue.record("expected an image icon")
            return
        }
        // A resource whose bundle lacks the asset traps inside NSImage, which fails the run as well.
        #expect(NSImage(resource: resource).isValid)
    }
}
