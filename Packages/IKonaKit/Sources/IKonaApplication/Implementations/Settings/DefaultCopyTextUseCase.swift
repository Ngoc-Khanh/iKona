import IKonaDomain

public struct DefaultCopyTextUseCase: CopyTextUseCase {
    private let pasteboard: any Pasteboard

    public init(pasteboard: any Pasteboard) { self.pasteboard = pasteboard }

    public func execute(_ command: CopyTextCommand) async throws {
        await pasteboard.copy(command.text)
    }
}
