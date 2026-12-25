import Foundation
@testable import IKonaInfrastructure
import Testing

@Suite("LineSplitter")
struct LineSplitterTests {
    @Test("a chunk with several lines yields each, without newlines")
    func severalLines() {
        var splitter = LineSplitter()
        #expect(splitter.append(Data("one\ntwo\n".utf8)) == ["one", "two"])
    }

    @Test("a line split across chunks is yielded once complete")
    func splitLine() {
        var splitter = LineSplitter()
        #expect(splitter.append(Data("Changing from mo".utf8)).isEmpty)
        #expect(splitter.append(Data("de .none to off\nnext".utf8)) == ["Changing from mode .none to off"])
        #expect(splitter.append(Data("\n".utf8)) == ["next"])
    }

    @Test("empty lines are kept")
    func emptyLines() {
        var splitter = LineSplitter()
        #expect(splitter.append(Data("\n\n".utf8)) == ["", ""])
    }
}
