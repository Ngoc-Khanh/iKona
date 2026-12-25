import IKonaDomain
import Testing

@Suite("IslandAppearance")
struct IslandAppearanceTests {
    @Test("an available choice is kept")
    func available() {
        #expect(IslandAppearance.glass.resolved(in: [.default, .clear, .glass]) == .glass)
    }

    @Test("an unavailable choice falls back to Default", arguments: [IslandAppearance.clear, .glass])
    func unavailable(_ appearance: IslandAppearance) {
        #expect(appearance.resolved(in: [.default]) == .default)
    }
}
