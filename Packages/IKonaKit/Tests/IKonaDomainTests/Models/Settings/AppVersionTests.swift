import IKonaDomain
import Testing

@Suite("AppVersion")
struct AppVersionTests {
    @Test("parses tags with or without v, short forms and a prerelease", arguments: [
        ("1.0.0", "1.0.0"), ("v1.2.3", "1.2.3"), ("1.2", "1.2.0"), ("2", "2.0.0"),
        ("v1.0.0-beta", "1.0.0-beta"), ("1.0.0-beta.2", "1.0.0-beta.2"),
    ])
    func parses(text: String, expected: String) throws {
        #expect(try #require(AppVersion(text)).description == expected)
    }

    @Test("rejects text that is not a version", arguments: ["", "v", "1.x", "1.2.3.4", "1.0.0-", "1.0.0-beta..2", "1.0.0-beta.", "1.0.0-.beta", "1.0.0-beta_1", "1.0.0-beta.01", "1.0.0-00", "-1.0.0", "latest"])
    func rejects(text: String) {
        #expect(AppVersion(text) == nil)
    }

    @Test("orders by semver", arguments: [
        ("1.0.0", "1.0.1"), ("1.0.9", "1.1.0"), ("1.9.0", "2.0.0"),
        ("1.0.0-beta", "1.0.0"), ("1.0.0-alpha", "1.0.0-beta"), ("1.0.0-beta", "1.0.0-beta.2"),
        ("1.0.0-beta.2", "1.0.0-beta.10"), ("1.0.0-1", "1.0.0-beta"),
        ("1.0.0-99999999999999999999", "1.0.0-100000000000000000000"), ("1.0.0", "1.0.1-beta"),
    ])
    func orders(lower: String, higher: String) throws {
        let low = try #require(AppVersion(lower))
        let high = try #require(AppVersion(higher))
        #expect(low < high)
        #expect(!(high < low))
    }

    @Test("a missing minor or patch equals zero")
    func equality() {
        #expect(AppVersion("1.2") == AppVersion("1.2.0"))
    }

    @Test("marking as prerelease adds the identifier only when there is none")
    func markedAsPrerelease() throws {
        #expect(try #require(AppVersion("1.0.0")).markedAsPrerelease("beta").description == "1.0.0-beta")
        #expect(try #require(AppVersion("1.0.0-rc.1")).markedAsPrerelease("beta").description == "1.0.0-rc.1")
    }
}
