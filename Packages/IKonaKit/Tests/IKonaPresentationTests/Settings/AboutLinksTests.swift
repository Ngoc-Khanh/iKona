import IKonaPresentation
import Testing

@MainActor
@Suite("AboutLinks")
struct AboutLinksTests {
    @Test("every fixed link opens its expected address")
    func fixedLinks() {
        #expect(AboutLinks.source?.absoluteString == "https://github.com/Ngoc-Khanh/iKona")
        #expect(AboutLinks.changelog?.absoluteString == "https://github.com/Ngoc-Khanh/iKona/blob/main/CHANGELOG.md")
        #expect(AboutLinks.reportBug?.absoluteString == "https://github.com/Ngoc-Khanh/iKona/issues/new")
        #expect(AboutLinks.author?.absoluteString == "https://github.com/Ngoc-Khanh")
        #expect(AboutLinks.email?.absoluteString == "mailto:me@ngockhanh.dev")
        #expect(AboutLinks.koFi?.absoluteString == "https://ko-fi.com/ngockhanhkrug")
    }

    @Test("the install guide follows the language")
    func installGuide() {
        #expect(AboutLinks.installGuide(languageCode: "vi")?.absoluteString
                == "https://github.com/Ngoc-Khanh/iKona/blob/main/docs/INSTALL.vi.md")
        #expect(AboutLinks.installGuide(languageCode: "en")?.absoluteString
                == "https://github.com/Ngoc-Khanh/iKona/blob/main/docs/INSTALL.md")
        #expect(AboutLinks.installGuide(languageCode: nil)?.absoluteString
                == "https://github.com/Ngoc-Khanh/iKona/blob/main/docs/INSTALL.md")
    }
}
