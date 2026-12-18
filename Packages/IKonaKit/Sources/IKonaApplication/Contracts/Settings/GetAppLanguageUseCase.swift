import IKonaDomain

public struct GetAppLanguageResult: Sendable, Equatable {
    public let language: AppLanguage
    public init(language: AppLanguage) { self.language = language }
}

/// Reads the language chosen in Settings.
public protocol GetAppLanguageUseCase: UseCase<Void, GetAppLanguageResult> {}
