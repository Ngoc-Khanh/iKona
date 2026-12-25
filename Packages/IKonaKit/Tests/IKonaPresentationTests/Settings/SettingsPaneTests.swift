@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("Settings pane")
struct SettingsPaneTests {
    @Test("a pane shows no status unless its feature reports one")
    func statusDefault() {
        let pane = SettingsPane(id: "about", title: "About", icon: .symbol("info"), tint: .gray, group: .about) { EmptyView() }
        #expect(pane.status() == nil)
    }

    @Test("a pane reports its feature's status and follows it when asked")
    func statusAndFollow() async {
        var followed = 0
        let pane = SettingsPane(
            id: "sound", title: "Sound", icon: .symbol("speaker"), tint: .red, group: .keys,
            status: { followed == 0 ? .off : .needsAccess }, follow: { followed += 1 }
        ) { EmptyView() }
        #expect(pane.status() == .off)
        await pane.follow()
        #expect(followed == 1)
        #expect(pane.status() == .needsAccess)
    }

    @Test("off wins over missing access, and nothing shows before the preferences load")
    func resolves() {
        #expect(SettingsPaneStatus(isLoaded: false, isEnabled: false, needsAccess: true) == nil)
        #expect(SettingsPaneStatus(isLoaded: true, isEnabled: false, needsAccess: true) == .off)
        #expect(SettingsPaneStatus(isLoaded: true, isEnabled: true, needsAccess: true) == .needsAccess)
        #expect(SettingsPaneStatus(isLoaded: true, isEnabled: true) == nil)
    }
}
