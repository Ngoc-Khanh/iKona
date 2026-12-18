import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("GitHubReleaseMapper")
struct GitHubReleaseMapperTests {
    private let mapper = GitHubReleaseMapper()

    private func json(_ releases: String) -> Data { Data("[\(releases)]".utf8) }

    private func entry(
        tag: String, draft: Bool = false, prerelease: Bool = false, assets: String = "", pageURL: String? = nil
    ) -> String {
        let pageURL = pageURL ?? "https://github.com/o/r/releases/tag/\(tag)"
        return """
        {"tag_name":"\(tag)","html_url":"\(pageURL)","draft":\(draft),
         "prerelease":\(prerelease),"assets":[\(assets)]}
        """
    }

    @Test("maps a release with its DMG asset")
    func mapsRelease() throws {
        let asset = """
        {"name":"iKona-1.0.0.dmg.sha256","browser_download_url":"https://github.com/o/r/releases/download/v1.0.0-beta/iKona-1.0.0.dmg.sha256"},
        {"name":"iKona-1.0.0.dmg","browser_download_url":"https://github.com/o/r/releases/download/v1.0.0-beta/iKona-1.0.0.dmg"}
        """
        let releases = try mapper.releases(from: json(entry(tag: "v1.0.0-beta", prerelease: true, assets: asset)))
        #expect(releases == [AppRelease(
            version: AppVersion("1.0.0-beta")!, isPrerelease: true,
            pageURL: URL(string: "https://github.com/o/r/releases/tag/v1.0.0-beta")!,
            downloadURL: URL(string: "https://github.com/o/r/releases/download/v1.0.0-beta/iKona-1.0.0.dmg")!
        )])
    }

    @Test("skips drafts and tags that are not versions")
    func skips() throws {
        let data = json([entry(tag: "v2.0.0", draft: true), entry(tag: "nightly"), entry(tag: "v1.0.0")].joined(separator: ","))
        #expect(try mapper.releases(from: data).map(\.version.description) == ["1.0.0"])
    }

    @Test("skips releases with a page outside HTTPS on github.com", arguments: [
        "https://example.com/o/r/releases/tag/v1.0.0",
        "https://subdomain.github.com/o/r/releases/tag/v1.0.0",
        "http://github.com/o/r/releases/tag/v1.0.0",
    ])
    func skipsUntrustedPage(pageURL: String) throws {
        let data = json([entry(tag: "v1.0.0", pageURL: pageURL), entry(tag: "v1.0.1")].joined(separator: ","))
        #expect(try mapper.releases(from: data).map(\.version.description) == ["1.0.1"])
    }

    @Test("omits downloads outside HTTPS on github.com", arguments: [
        "https://objects.githubusercontent.com/o/r/releases/download/v1.0.0/iKona-1.0.0.dmg",
        "http://github.com/o/r/releases/download/v1.0.0/iKona-1.0.0.dmg",
    ])
    func omitsUntrustedDownload(downloadURL: String) throws {
        let asset = #"{"name":"iKona-1.0.0.dmg","browser_download_url":"\#(downloadURL)"}"#
        let releases = try mapper.releases(from: json(entry(tag: "v1.0.0", assets: asset)))
        let release = try #require(releases.first)
        #expect(release.downloadURL == nil)
    }

    @Test("accepts an uppercase DMG suffix")
    func uppercaseDMG() throws {
        let url = "https://github.com/o/r/releases/download/v1.0.0/iKona-1.0.0.DMG"
        let asset = #"{"name":"iKona-1.0.0.DMG","browser_download_url":"\#(url)"}"#
        let releases = try mapper.releases(from: json(entry(tag: "v1.0.0", assets: asset)))
        #expect(releases.first?.downloadURL?.absoluteString == url)
    }

    @Test("a release without a DMG has no download")
    func noDMG() throws {
        let releases = try mapper.releases(from: json(entry(tag: "v1.0.0")))
        #expect(releases.count == 1)
        #expect(releases.first?.version == AppVersion("1.0.0"))
        #expect(releases.first?.downloadURL == nil)
    }

    @Test("malformed data is an invalid response")
    func malformed() {
        #expect(throws: UpdateCheckError.invalidResponse) { try mapper.releases(from: Data("{\"message\":\"Not Found\"}".utf8)) }
    }
}
