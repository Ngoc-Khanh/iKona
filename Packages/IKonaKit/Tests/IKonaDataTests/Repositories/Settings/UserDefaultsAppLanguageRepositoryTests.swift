@testable import IKonaData
import IKonaDomain
import Testing
import IKonaDataTestSupport

@Suite("UserDefaultsAppLanguageRepository")
struct UserDefaultsAppLanguageRepositoryTests {
    private let storage = TemporaryDefaults()

    @Test("an empty store follows the system")
    func emptyIsSystem() async {
        defer { storage.remove() }
        #expect(await UserDefaultsAppLanguageRepository(defaults: storage.defaults).load() == .system)
    }

    @Test("choosing Vietnamese stores the choice and overrides AppleLanguages in the app domain")
    func vietnamese() async {
        defer { storage.remove() }
        let repository = UserDefaultsAppLanguageRepository(defaults: storage.defaults)

        await repository.save(.vietnamese)

        #expect(await repository.load() == .vietnamese)
        #expect(storage.storedValues["AppleLanguages"] as? [String] == ["vi"])
    }

    @Test("going back to the system removes the AppleLanguages override")
    func backToSystem() async {
        defer { storage.remove() }
        let repository = UserDefaultsAppLanguageRepository(defaults: storage.defaults)
        await repository.save(.english)

        await repository.save(.system)

        #expect(await repository.load() == .system)
        #expect(storage.storedValues["AppleLanguages"] == nil)
    }
}
