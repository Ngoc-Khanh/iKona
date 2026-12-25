import Foundation

public nonisolated enum CommandRunnerError: Error, Sendable, Equatable {
    case timedOut
}

/// Runs one command to completion and returns its standard output and error. Output goes to a temporary
/// file, so a chatty command cannot fill a pipe and stall.
public nonisolated enum CommandRunner {
    /// Throws `CommandRunnerError.timedOut` when `timeout` passes, `CancellationError` when cancelled.
    public static func run(
        _ executableURL: URL,
        arguments: [String],
        currentDirectory: URL? = nil,
        environment: [String: String]? = nil,
        timeout: Duration = .seconds(20)
    ) async throws -> String {
        try Task.checkCancellation()
        let outputURL = FileManager.default.temporaryDirectory.appending(path: "ikona-\(UUID().uuidString).txt")
        FileManager.default.createFile(
            atPath: outputURL.path(), contents: nil, attributes: [.posixPermissions: 0o600]
        )
        defer { try? FileManager.default.removeItem(at: outputURL) }
        let output = try FileHandle(forWritingTo: outputURL)
        defer { try? output.close() }

        let process = Process()
        process.executableURL = executableURL
        process.arguments = arguments
        process.currentDirectoryURL = currentDirectory
        if let environment { process.environment = environment }
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = output
        let (exits, exit) = AsyncStream.makeStream(of: Bool.self)
        process.terminationHandler = { finished in
            exit.yield(finished.terminationReason == .uncaughtSignal)
            exit.finish()
        }
        try process.run()

        let processID = process.processIdentifier
        let watchdog = Task {
            try await Task.sleep(for: timeout)
            kill(processID, SIGKILL)
        }
        defer { watchdog.cancel() }
        // Unstructured, so cancelling the caller does not end the wait before the process has gone.
        let waiting = Task { () -> Bool in
            for await wasKilled in exits { return wasKilled }
            return false
        }
        let wasKilled = await withTaskCancellationHandler {
            await waiting.value
        } onCancel: {
            kill(processID, SIGKILL)
        }
        try Task.checkCancellation()
        guard !wasKilled else { throw CommandRunnerError.timedOut }
        return String(decoding: try Data(contentsOf: outputURL), as: UTF8.self)
    }
}
