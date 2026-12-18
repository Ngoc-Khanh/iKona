@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("Settings navigation")
struct SettingsNavigationTests {
    private static func pane(_ id: String, _ group: SettingsPaneGroup) -> SettingsPane {
        SettingsPane(id: id, title: id, icon: .symbol("gearshape"), tint: .gray, group: group) { EmptyView() }
    }

    private let panes = [
        pane("about", .about),
        pane("music", .activities),
        pane("sound", .systemKeys),
        pane("general", .general),
        pane("battery", .activities),
        pane("island", .general),
    ]

    @Test("panes are grouped in group order, keeping their order inside a group")
    func groups() {
        let sections = SettingsNavigation.sections(of: panes)
        #expect(sections.map(\.group) == [.general, .activities, .systemKeys, .about])
        #expect(sections.map { $0.panes.map(\.id) } == [["general", "island"], ["music", "battery"], ["sound"], ["about"]])
    }

    @Test("a group without panes is left out")
    func skipsEmptyGroups() {
        let sections = SettingsNavigation.sections(of: [Self.pane("sound", .systemKeys)])
        #expect(sections.map(\.group) == [.systemKeys])
    }

    @Test("the stored pane is selected when it still exists")
    func keepsStoredPane() {
        #expect(SettingsNavigation.selectedID(stored: "battery", in: panes) == "battery")
    }

    @Test("an unknown or empty stored pane falls back to the first pane in the sidebar")
    func fallsBack() {
        #expect(SettingsNavigation.selectedID(stored: "gone", in: panes) == "general")
        #expect(SettingsNavigation.selectedID(stored: "", in: panes) == "general")
        #expect(SettingsNavigation.selectedID(stored: "", in: []) == nil)
    }
}
