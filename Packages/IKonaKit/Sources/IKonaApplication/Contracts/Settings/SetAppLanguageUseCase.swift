import IKonaDomain

public struct SetAppLanguageCommand: Sendable, Equatable {
    public let language: AppLanguage
    public init(language: AppLanguage) { self.language = language }
}

/// Saves the language; it takes effect at the next launch.
public protocol SetAppLanguageUseCase: UseCase<SetAppLanguageCommand, Void> {}
