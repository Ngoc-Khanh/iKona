import Foundation
import IKonaDomain

/// Reads the limits from the user's own Claude Code, which signs in by itself; iKona never sees a
/// credential. `--safe-mode` skips hooks and plugins, and no session is saved.
public nonisolated struct ClaudeCommandLineUsageSource: ClaudeUsageSource {
    private let locator = ClaudeCommandLineLocator()
    private let parser = ClaudeUsageOutputParser()

    public init() {}

    public func currentUsage() async throws -> ClaudeUsage.Report {
        let output: String
        do {
            output = try await run(["-p", "/usage", "--safe-mode", "--no-session-persistence"])
        } catch CommandRunnerError.timedOut {
            throw ClaudeUsageError.timedOut
        }
        return try parser.report(from: output, now: Date())
    }

    public func currentPlan() async -> String? {
        guard let output = try? await run(["auth", "status"]) else { return nil }
        return parser.plan(from: output)
    }

    private func run(_ arguments: [String]) async throws -> String {
        let executableURL = try await locator.locate()
        // An empty directory of its own, so no project is loaded.
        let directory = URL.applicationSupportDirectory.appending(path: "iKona/ClaudeUsage")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var environment = ProcessInfo.processInfo.environment
        // Script installs need the interpreter that sits next to them.
        environment["PATH"] = executableURL.deletingLastPathComponent().path() + ":/usr/bin:/bin"
        return try await CommandRunner.run(
            executableURL, arguments: arguments, currentDirectory: directory, environment: environment
        )
    }
}
