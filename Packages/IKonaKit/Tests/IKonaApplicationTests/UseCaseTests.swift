import IKonaApplication
import Testing

@Suite("UseCase")
struct UseCaseTests {
    @Test("execute() forwards to execute(_:) when the command is Void")
    func executeWithoutCommand() async throws {
        let useCase = CountingUseCase()

        let result = try await useCase.execute()

        #expect(result == 1)
    }

    @Test("execute(_:) passes the command through")
    func executeWithCommand() async throws {
        let useCase = DoublingUseCase()

        let result = try await useCase.execute(21)

        #expect(result == 42)
    }
}

private struct CountingUseCase: UseCase {
    func execute(_ command: Void) async throws -> Int { 1 }
}

private struct DoublingUseCase: UseCase {
    func execute(_ command: Int) async throws -> Int { command * 2 }
}
