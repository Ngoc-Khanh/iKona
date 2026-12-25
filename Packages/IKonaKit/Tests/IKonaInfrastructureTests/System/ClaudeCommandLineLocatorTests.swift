import IKonaDomain
import Foundation
@testable import IKonaInfrastructure
import Testing

@Suite("ClaudeCommandLineLocator")
struct ClaudeCommandLineLocatorTests {
    private func locator(existing: Set<String>, shell: String?) -> ClaudeCommandLineLocator {
        ClaudeCommandLineLocator(
            homeDirectory: URL(filePath: "/Users/me"),
            isExecutable: { existing.contains($0) },
            shellLookup: { shell }
        )
    }

    @Test("prefers the usual directories")
    func usualDirectories() async throws {
        let url = try await locator(existing: ["/opt/homebrew/bin/claude"], shell: nil).locate()
        #expect(url.path() == "/opt/homebrew/bin/claude")
    }

    @Test("asks the shell and takes its last path")
    func asksShell() async throws {
        let output = "welcome\n/Users/me/.nvm/bin/claude\n"
        let url = try await locator(existing: ["/Users/me/.nvm/bin/claude"], shell: output).locate()
        #expect(url.path() == "/Users/me/.nvm/bin/claude")
    }

    @Test("fails when nothing is found")
    func notFound() async {
        await #expect(throws: ClaudeUsageError.commandNotFound) {
            try await locator(existing: [], shell: "claude not found").locate()
        }
    }
}
