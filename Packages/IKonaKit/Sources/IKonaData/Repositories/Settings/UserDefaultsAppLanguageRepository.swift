import Foundation
import IKonaDomain

/// Stores the language choice under `app.language` and mirrors it into the app domain's
/// `AppleLanguages`, which Foundation reads at the next launch. The global domain is never touched.
public actor UserDefaultsAppLanguageRepository: AppLanguageRepository {
    private static let languageKey = "app.language"
    private static let appleLanguagesKey = "AppleLanguages"

    private let defaults: UserDefaults
    private let mapper = AppLanguageMapper()

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> AppLanguage {
        mapper.language(fromStoredValue: defaults.string(forKey: Self.languageKey))
    }

    public func save(_ language: AppLanguage) {
        defaults.set(mapper.storedValue(for: language), forKey: Self.languageKey)
        if let appleLanguages = mapper.appleLanguages(for: language) {
            defaults.set(appleLanguages, forKey: Self.appleLanguagesKey)
        } else {
            defaults.removeObject(forKey: Self.appleLanguagesKey)
        }
    }
}
