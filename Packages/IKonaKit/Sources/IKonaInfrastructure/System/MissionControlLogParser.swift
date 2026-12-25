/// Reads the Dock's Mission Control mode changes from its unified log lines.
///
/// The Dock logs `Changing from mode <old> to <new>` under subsystem `com.apple.dock`, category
/// `missioncontrol`. Mission Control moves to `.showAllWindows` then `missionControl`, App Exposé to
/// `.showFrontWindows` then `appExpose(…)`, and leaving either moves to `.none` then `off`.
nonisolated enum MissionControlLogParser {
    /// The `log stream` predicate that selects those lines.
    static let predicate = #"subsystem == "com.apple.dock" AND category == "missioncontrol""#

    private static let marker = "Changing from mode "
    private static let openModes = [".showAllWindows", "missionControl", ".showFrontWindows", "appExpose"]
    private static let closedModes = [".none", "off"]

    /// Whether Mission Control is open after `line`, or `nil` when the line is not a mode change the
    /// island cares about.
    static func isOpen(after line: some StringProtocol) -> Bool? {
        guard let markerRange = line.range(of: marker),
              let arrow = line[markerRange.upperBound...].range(of: " to ")
        else { return nil }
        let mode = line[arrow.upperBound...].trimmingCharacters(in: .whitespaces)
        if openModes.contains(where: { mode.hasPrefix($0) }) { return true }
        if closedModes.contains(mode) { return false }
        return nil
    }
}
