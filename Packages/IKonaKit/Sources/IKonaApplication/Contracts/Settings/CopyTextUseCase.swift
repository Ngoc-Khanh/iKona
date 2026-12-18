public struct CopyTextCommand: Sendable, Equatable {
    public let text: String
    public init(text: String) { self.text = text }
}

/// Puts text on the system clipboard.
public protocol CopyTextUseCase: UseCase<CopyTextCommand, Void> {}
