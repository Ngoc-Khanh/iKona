import SwiftUI

/// The Settings window: a sidebar of panes grouped by role, like System Settings, and the selected pane
/// beside it.
public struct SettingsRootView: View {
    public static let size = CGSize(width: 720, height: 560)
    private static let sidebarWidth: CGFloat = 190

    private let panes: [SettingsPane]
    private let sections: [SettingsNavigation.Section]
    @SceneStorage("settings.selectedPane") private var storedPaneID = ""

    public init(panes: [SettingsPane]) {
        self.panes = panes
        sections = SettingsNavigation.sections(of: panes)
    }

    /// A plain row instead of `NavigationSplitView`: its divider can collapse the sidebar by dragging, and
    /// with no sidebar toggle the window could then never get it back. A fixed frame needs no resizing.
    public var body: some View {
        HStack(spacing: 0) {
            List(selection: selection) {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.panes) { pane in
                            row(for: pane).tag(pane.id)
                        }
                    } header: {
                        section.group.title
                    }
                }
            }
            .listStyle(.sidebar)
            .frame(width: Self.sidebarWidth)
            Divider()
            NavigationStack {
                if let pane = selectedPane {
                    pane.content
                        .id(pane.id)
                        .navigationTitle(pane.title)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }

    private var selectedID: String? {
        SettingsNavigation.selectedID(stored: storedPaneID, in: panes)
    }

    private var selectedPane: SettingsPane? {
        panes.first { $0.id == selectedID }
    }

    private var selection: Binding<String?> {
        Binding(
            get: { selectedID },
            set: { newID in
                if let newID { storedPaneID = newID }
            }
        )
    }

    /// A badged pane reads as not here yet: a dimmer name and tile, and the badge at the trailing edge.
    private func row(for pane: SettingsPane) -> some View {
        Label {
            HStack(spacing: 6) {
                Text(verbatim: pane.title)
                    .foregroundStyle(pane.badge == nil ? .primary : .secondary)
                if let badge = pane.badge {
                    Spacer(minLength: 0)
                    badge.title
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(.quaternary, in: Capsule())
                        .accessibilityHidden(true)
                }
            }
        } icon: {
            SettingsIconTile(icon: pane.icon, tint: pane.tint)
                .opacity(pane.badge == nil ? 1 : 0.6)
        }
        // VoiceOver reads the badge as the row's value: "Sound, Soon".
        .accessibilityValue(pane.badge?.title ?? Text(verbatim: ""))
    }
}

#Preview {
    SettingsRootView(panes: [
        SettingsPane(id: "general", title: "General", icon: .symbol("gearshape"), tint: .gray, group: .general) {
            Text(verbatim: "General pane").padding()
        },
        SettingsPane(id: "music", title: "Music", icon: .symbol("music.note"), tint: .pink, group: .activities) {
            Text(verbatim: "Music pane").padding()
        },
        SettingsPane(id: "battery", title: "Battery", icon: .symbol("battery.75percent"), tint: .green, group: .activities) {
            Text(verbatim: "Battery pane").padding()
        },
    ] + UpcomingFeature.all.map { feature in
        SettingsPane(
            id: feature.id, title: feature.title, icon: feature.icon, tint: feature.tint, group: feature.group,
            badge: .soon
        ) {
            UpcomingFeatureSettingsView(feature: feature)
        }
    })
}
