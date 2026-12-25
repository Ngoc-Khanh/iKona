import Foundation
@testable import IKonaInfrastructure
import os
import Testing

@Suite("UnifiedLogStream")
struct UnifiedLogStreamTests {
    private enum Seen: Equatable {
        case value(Int)
        case interrupted
    }

    /// Reads `events` in a task until `count` events arrive or 3 seconds pass, then cancels the task, the
    /// way an owner stops observing. Breaking out of the loop would leave the stream running.
    private static func take(_ count: Int, from events: AsyncStream<UnifiedLogEvent<Int>>) async throws -> [Seen] {
        let seen = OSAllocatedUnfairLock(initialState: [Seen]())
        let task = Task {
            for await event in events {
                switch event {
                case .value(let value): seen.withLock { $0.append(.value(value)) }
                case .interrupted: seen.withLock { $0.append(.interrupted) }
                }
            }
        }
        defer { task.cancel() }
        var waited: Duration = .zero
        while seen.withLock({ $0.count }) < count, waited < .seconds(3) {
            try await Task.sleep(for: .milliseconds(10))
            waited += .milliseconds(10)
        }
        return seen.withLock { Array($0.prefix(count)) }
    }

    @Test("lines that parse arrive in order, then an interruption when the process exits")
    func parsedLinesThenInterruption() async throws {
        let events = UnifiedLogStream.events(
            arguments: ["-c", "printf 'one 1\\nnoise\\ntwo 2\\n'"],
            label: "test",
            parse: { Int($0.split(separator: " ").last ?? "") }
        )
        #expect(try await Self.take(3, from: events) == [.value(1), .value(2), .interrupted])
    }

    @Test("the process is started again after it exits")
    func restartsAfterExit() async throws {
        let events = UnifiedLogStream.events(
            arguments: ["-c", "echo 7"],
            label: "test",
            parse: { Int($0) },
            initialRestartDelay: .milliseconds(10)
        )
        #expect(try await Self.take(4, from: events) == [.value(7), .interrupted, .value(7), .interrupted])
    }

    @Test("a line split across writes is parsed once complete")
    func lineSplitAcrossWrites() async throws {
        let events = UnifiedLogStream.events(
            arguments: ["-c", "printf '4'; sleep 0.1; printf '2\\n'"],
            label: "test",
            parse: { Int($0) }
        )
        #expect(try await Self.take(2, from: events) == [.value(42), .interrupted])
    }

    @Test("cancelling the reading task closes the process's input, so it ends")
    func cancellingClosesInput() async throws {
        let marker = FileManager.default.temporaryDirectory
            .appending(path: "UnifiedLogStreamTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: marker) }
        let events = UnifiedLogStream.events(
            arguments: ["-c", "echo 1; read -r _; touch \"$1\"", "sh", marker.path],
            label: "test",
            parse: { Int($0) }
        )
        #expect(try await Self.take(1, from: events) == [.value(1)])
        var waited: Duration = .zero
        while !FileManager.default.fileExists(atPath: marker.path), waited < .seconds(3) {
            try await Task.sleep(for: .milliseconds(20))
            waited += .milliseconds(20)
        }
        #expect(FileManager.default.fileExists(atPath: marker.path))
    }
}
