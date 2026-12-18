import IKonaDomain
import Testing

@Suite("IslandActivityKind")
struct IslandActivityKindTests {
    @Test("a string literal and the initializer produce the same kind")
    func literalEqualsInitializer() {
        let literal: IslandActivityKind = "music"

        #expect(literal == IslandActivityKind("music"))
        #expect(literal.rawValue == "music")
    }

    @Test("the demo kind is \"demo\"")
    func demoKind() {
        #expect(IslandActivityKind.demo.rawValue == "demo")
    }
}
