@testable import IKonaPresentation
import Testing

@Suite("Settings choice move")
struct SettingsChoiceMoveTests {
    private let options = ["solid", "clear", "glass"]

    @Test("the arrow keys step to the neighbour and stop at the ends")
    func steps() {
        #expect(SettingsChoiceMove.neighbour(of: "clear", in: options, forward: true) == "glass")
        #expect(SettingsChoiceMove.neighbour(of: "clear", in: options, forward: false) == "solid")
        #expect(SettingsChoiceMove.neighbour(of: "glass", in: options, forward: true) == nil)
        #expect(SettingsChoiceMove.neighbour(of: "solid", in: options, forward: false) == nil)
    }

    @Test("with nothing chosen the arrow keys start at the near end")
    func startsAtAnEnd() {
        #expect(SettingsChoiceMove.neighbour(of: nil, in: options, forward: true) == "solid")
        #expect(SettingsChoiceMove.neighbour(of: nil, in: options, forward: false) == "glass")
        #expect(SettingsChoiceMove.neighbour(of: nil, in: [String](), forward: true) == nil)
    }
}
