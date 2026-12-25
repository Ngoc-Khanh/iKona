@testable import IKonaInfrastructure
import Testing

@Suite("MissionControlLogParser")
struct MissionControlLogParserTests {
    private let prefix = "2026-12-19 14:04:35.653 Df Dock[1280:2913] [com.apple.dock:missioncontrol] "

    @Test("entering Mission Control or App Exposé reads as open", arguments: [
        "Changing from mode .none to .showAllWindows",
        "Changing from mode .showAllWindows to missionControl",
        "Changing from mode .none to .showFrontWindows",
        "Changing from mode .showFrontWindows to appExpose(process(hi:0, low: 4588640))",
    ])
    func open(_ message: String) {
        #expect(MissionControlLogParser.isOpen(after: prefix + message) == true)
    }

    @Test("leaving reads as closed", arguments: [
        "Changing from mode .showAllWindows to .none",
        "Changing from mode .none to off",
    ])
    func closed(_ message: String) {
        #expect(MissionControlLogParser.isOpen(after: prefix + message) == false)
    }

    @Test("other lines and unknown modes are ignored", arguments: [
        "Filtering the log data using \"subsystem == \\\"com.apple.dock\\\"\"",
        "Timestamp               Ty Process[PID:TID]",
        "Changing from mode .none to .showDesktop",
        "Changing from mode .none",
        "",
    ])
    func ignored(_ line: String) {
        #expect(MissionControlLogParser.isOpen(after: line) == nil)
    }
}
