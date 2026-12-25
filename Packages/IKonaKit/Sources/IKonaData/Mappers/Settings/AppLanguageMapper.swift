import IKonaDomain

/// Converts `AppLanguage` to the stored `app.language` value and to the `AppleLanguages` override.
struct AppLanguageMapper {
    private enum Value {
        static let system = "system"
        static let english = "english"
        static let vietnamese = "vietnamese"
    }

    func storedValue(for language: AppLanguage) -> String {
        switch language {
        case .system: Value.system
        case .english: Value.english
        case .vietnamese: Value.vietnamese
        }
    }

    /// Missing or unknown values mean `.system`.
    func language(fromStoredValue value: String?) -> AppLanguage {
        switch value {
        case Value.english: .english
        case Value.vietnamese: .vietnamese
        default: .system
        }
    }

    /// The `AppleLanguages` value for the app's own domain, or `nil` to follow the system.
    func appleLanguages(for language: AppLanguage) -> [String]? {
        switch language {
        case .system: nil
        case .english: ["en"]
        case .vietnamese: ["vi"]
        }
    }
}
