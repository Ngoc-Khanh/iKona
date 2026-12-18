@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("Upcoming features")
struct UpcomingFeatureTests {
    @Test("the announced features keep the ids of the panes that bring them")
    func ids() {
        #expect(Set(UpcomingFeature.all.map(\.id)) == ["claude", "airPods", "display", "sound"])
        #expect(UpcomingFeature.all.count == 4)
    }

    @Test("each feature sits in the group its pane belongs to")
    func groups() {
        let groups = Dictionary(uniqueKeysWithValues: UpcomingFeature.all.map { ($0.id, $0.group) })
        #expect(groups == ["claude": .activities, "airPods": .activities, "display": .systemKeys, "sound": .systemKeys])
    }

    @Test("every feature has a title and a summary")
    func texts() {
        for feature in UpcomingFeature.all {
            #expect(!feature.title.isEmpty)
            #expect(!feature.summary.isEmpty)
        }
    }

    @Test("a pane has no badge unless it asks for one")
    func badgeDefault() {
        let plain = SettingsPane(id: "music", title: "Music", icon: .symbol("music.note"), tint: .pink, group: .activities) {
            EmptyView()
        }
        let announced = SettingsPane(
            id: "sound", title: "Sound", icon: .symbol("speaker.wave.2.fill"), tint: .red, group: .systemKeys,
            badge: .soon
        ) {
            EmptyView()
        }
        #expect(plain.badge == nil)
        #expect(announced.badge == .soon)
    }
}
