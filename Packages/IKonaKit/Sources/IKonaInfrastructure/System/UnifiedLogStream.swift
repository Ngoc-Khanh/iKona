import Foundation
import os

/// What `UnifiedLogStream` reports: a value parsed from a matching line, or that `log` stopped and lines
/// may have been missed until it restarts.
public nonisolated enum UnifiedLogEvent<Value: Sendable>: Sendable {
    case value(Value)
    case interrupted
}

/// Follows the unified log through `/usr/bin/log stream`, for system state that only a log line announces.
///
/// Each line is parsed on the reading thread, so only lines that matter reach the consumer. If `log` exits
/// it is restarted after 1, 2, 4… seconds, up to 30; the delay starts over once a value arrives. `log`
/// runs under `/bin/sh` beside a reader of iKona's pipe, which stops it when the pipe closes: when the task
/// iterating the stream is cancelled, or iKona quits or is killed. Otherwise it would live on until the next
/// matching line.
///
/// Output is read through a readability handler, not `FileHandle.bytes`: those share one serial queue
/// across the app, where a read waiting on a quiet pipe would hold up every other reader.
public nonisolated enum UnifiedLogStream {
    static let initialRestartDelay: Duration = .seconds(1)
    static let maximumRestartDelay: Duration = .seconds(30)

    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "System")
    /// Runs `log stream` with the predicate in `$1`; exits when `log` does, and stops `log` once stdin closes.
    private static let script = """
        exec 3<&0
        /usr/bin/log stream --style compact --predicate "$1" &
        log=$!
        (read -r _ <&3; kill "$log") >/dev/null 2>&1 &
        wait "$log"
        """

    /// Streams the values `parse` finds in lines matching `predicate`, until the task iterating it is cancelled.
    /// Breaking out of the loop does not end the stream; cancel the task instead.
    /// - Parameters:
    ///   - label: names the stream in iKona's own log.
    ///   - parse: returns `nil` for a line that does not matter.
    public static func events<Value: Sendable>(
        predicate: String,
        label: String,
        parse: @escaping @Sendable (String) -> Value?
    ) -> AsyncStream<UnifiedLogEvent<Value>> {
        events(arguments: ["-c", script, "sh", predicate], label: label, parse: parse)
    }

    /// Runs `/bin/sh` with `arguments`; tests pass a script of their own.
    static func events<Value: Sendable>(
        arguments: [String],
        label: String,
        parse: @escaping @Sendable (String) -> Value?,
        initialRestartDelay: Duration = initialRestartDelay
    ) -> AsyncStream<UnifiedLogEvent<Value>> {
        let (stream, continuation) = AsyncStream.makeStream(of: UnifiedLogEvent<Value>.self)
        let task = Task.detached {
            var delay = initialRestartDelay
            while !Task.isCancelled {
                let sawValue = await runOnce(arguments: arguments, label: label, parse: parse, continuation: continuation)
                guard !Task.isCancelled else { break }
                continuation.yield(.interrupted)
                if sawValue { delay = initialRestartDelay }
                logger.warning("log stream for \(label, privacy: .public) exited; restarting in \(delay)")
                do { try await Task.sleep(for: delay) } catch { break }
                delay = min(delay * 2, maximumRestartDelay)
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return stream
    }

    /// Runs `log` once, until it exits or the task is cancelled. Returns whether any line parsed.
    private static func runOnce<Value: Sendable>(
        arguments: [String],
        label: String,
        parse: @escaping @Sendable (String) -> Value?,
        continuation: AsyncStream<UnifiedLogEvent<Value>>.Continuation
    ) async -> Bool {
        let process = Process()
        let input = Pipe()
        let output = Pipe()
        process.executableURL = URL(filePath: "/bin/sh")
        process.arguments = arguments
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            logger.error("Could not start log stream for \(label, privacy: .public): \(error.localizedDescription)")
            return false
        }
        let state = OSAllocatedUnfairLock(initialState: (splitter: LineSplitter(), sawValue: false))
        let writer = input.fileHandleForWriting
        await withTaskCancellationHandler {
            await withCheckedContinuation { (finished: CheckedContinuation<Void, Never>) in
                output.fileHandleForReading.readabilityHandler = { handle in
                    let chunk = handle.availableData
                    guard !chunk.isEmpty else {
                        handle.readabilityHandler = nil
                        finished.resume()
                        return
                    }
                    let lines = state.withLock { $0.splitter.append(chunk) }
                    for line in lines {
                        guard let value = parse(line) else { continue }
                        state.withLock { $0.sawValue = true }
                        continuation.yield(.value(value))
                    }
                }
            }
        } onCancel: {
            // The reader beside `log` stops it, so the pipe reaches its end and the wait above returns.
            try? writer.close()
        }
        try? writer.close()
        if process.isRunning { process.terminate() }
        return state.withLock { $0.sawValue }
    }
}
