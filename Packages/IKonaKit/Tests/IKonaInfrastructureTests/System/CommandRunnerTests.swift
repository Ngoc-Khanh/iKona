import Foundation
@testable import IKonaInfrastructure
import Testing

@Suite("CommandRunner")
struct CommandRunnerTests {
    @Test("captures the output")
    func capturesOutput() async throws {
        let output = try await CommandRunner.run(URL(filePath: "/bin/echo"), arguments: ["hello"])
        #expect(output == "hello\n")
    }

    @Test("kills a command that runs too long", .timeLimit(.minutes(1)))
    func timesOut() async {
        await #expect(throws: CommandRunnerError.timedOut) {
            try await CommandRunner.run(
                URL(filePath: "/bin/sleep"), arguments: ["30"], timeout: .milliseconds(100)
            )
        }
    }

    @Test("cancellation stops the command", .timeLimit(.minutes(1)))
    func cancellation() async {
        let task = Task { try await CommandRunner.run(URL(filePath: "/bin/sleep"), arguments: ["30"]) }
        try? await Task.sleep(for: .milliseconds(100))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
