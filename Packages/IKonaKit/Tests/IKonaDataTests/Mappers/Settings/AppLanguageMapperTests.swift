@testable import IKonaData
import IKonaDomain
import Testing

@Suite("AppLanguageMapper")
struct AppLanguageMapperTests {
    private let mapper = AppLanguageMapper()

    @Test("every language survives a round trip", arguments: AppLanguage.allCases)
    func roundTrip(language: AppLanguage) {
        #expect(mapper.language(fromStoredValue: mapper.storedValue(for: language)) == language)
    }

    @Test("missing or unknown values mean the system language")
    func unknown() {
        #expect(mapper.language(fromStoredValue: nil) == .system)
        #expect(mapper.language(fromStoredValue: "klingon") == .system)
    }

    @Test("only explicit choices override AppleLanguages")
    func appleLanguages() {
        #expect(mapper.appleLanguages(for: .english) == ["en"])
        #expect(mapper.appleLanguages(for: .vietnamese) == ["vi"])
        #expect(mapper.appleLanguages(for: .system) == nil)
    }
}
