import Foundation
import IKonaDomain

/// Finds the user's `claude` binary. A GUI app does not inherit the shell's `PATH`, so after the usual
/// directories it asks the login shell, which covers installs such as nvm.
actor ClaudeCommandLineLocator {
    private let homeDirectory: URL
    private let isExecutable: @Sendable (String) -> Bool
    private let shellLookup: @Sendable () async throws -> String?
    private var found: URL?

    init(
        homeDirectory: URL = .homeDirectory,
        isExecutable: @escaping @Sendable (String) -> Bool = {
            FileManager.default.isExecutableFile(atPath: $0)
        },
        shellLookup: @escaping @Sendable () async throws -> String? = ClaudeCommandLineLocator.askLoginShell
    ) {
        self.homeDirectory = homeDirectory
        self.isExecutable = isExecutable
        self.shellLookup = shellLookup
    }

    func locate() async throws -> URL {
        if let found, isExecutable(found.path()) { return found }
        let usual = [
            homeDirectory.appending(path: ".local/bin/claude").path(),
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
        ]
        var path = usual.first(where: isExecutable)
        if path == nil {
            path = try await shellLookup()?
                .split(separator: "\n")
                .last { $0.hasPrefix("/") }
                .map(String.init)
        }
        guard let path, isExecutable(path) else { throw ClaudeUsageError.commandNotFound }
        let url = URL(filePath: path)
        found = url
        return url
    }

    static let askLoginShell: @Sendable () async throws -> String? = {
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        return try await CommandRunner.run(
            URL(filePath: shell), arguments: ["-lic", "command -v claude"], timeout: .seconds(10)
        )
    }
}
