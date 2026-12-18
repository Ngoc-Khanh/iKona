import IKonaPresentation
import Testing

@MainActor
@Suite("AboutLinks")
struct AboutLinksTests {
    @Test("every fixed link is a valid URL")
    func valid() {
        let links = [AboutLinks.source, AboutLinks.changelog, AboutLinks.reportBug, AboutLinks.author,
                     AboutLinks.email, AboutLinks.koFi]
        #expect(links.allSatisfy { $0 != nil })
    }

    @Test("the install guide follows the language")
    func installGuide() {
        #expect(AboutLinks.installGuide(languageCode: "vi")?.lastPathComponent == "INSTALL.vi.md")
        #expect(AboutLinks.installGuide(languageCode: "en")?.lastPathComponent == "INSTALL.md")
        #expect(AboutLinks.installGuide(languageCode: nil)?.lastPathComponent == "INSTALL.md")
    }
}
