import SwiftUI

/// The Settings window: one sheet of glass with the panes grouped in a floating sidebar and the selected
/// pane beside it.
public struct SettingsRootView: View {
    public static let defaultSize = CGSize(width: 780, height: 680)
    private static let minimumSize = CGSize(width: 720, height: 520)
    private static let sidebarWidth: CGFloat = 200
    /// Clear room above the sidebar's list for the window's traffic lights.
    private static let titleBarHeight: CGFloat = 56

    private let panes: [SettingsPane]
    private let sections: [SettingsNavigation.Section]
    @SceneStorage("settings.selectedPane") private var storedPaneID = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var islandMorph = SettingsIslandMorph()

    public init(panes: [SettingsPane]) {
        self.panes = panes
        sections = SettingsNavigation.sections(of: panes)
    }

    /// A plain row instead of `NavigationSplitView`: its divider can collapse the sidebar by dragging, and
    /// with no sidebar toggle the window could then never get it back. A fixed frame needs no resizing.
    public var body: some View {
        HStack(spacing: 0) {
            sidebar
            detail
        }
        .frame(
            minWidth: Self.minimumSize.width, maxWidth: .infinity, minHeight: Self.minimumSize.height, maxHeight: .infinity
        )
        .ignoresSafeArea()
        .background { SettingsBackdrop().ignoresSafeArea() }
        .containerBackground(.clear, for: .window)
        .navigationTitle(selectedPane?.title ?? "")
        .toolbar(removing: .title)
        .toolbar { trafficLightInset }
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .task { await followPanes() }
    }

    /// An empty toolbar gives the window the taller title bar, whose traffic lights sit inside the
    /// sidebar's rounded corner instead of on its edge.
    @ToolbarContentBuilder private var trafficLightInset: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
        }
        .sharedBackgroundVisibility(.hidden)
    }

    private var sidebar: some View {
        let outline = RoundedRectangle(cornerRadius: SettingsSurface.panelRadius, style: .continuous)
        return List(selection: selection) {
            ForEach(sections) { section in
                Section {
                    ForEach(section.panes) { pane in
                        SettingsSidebarRow(pane: pane).tag(pane.id)
                    }
                } header: {
                    section.group.title
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .padding(.top, Self.titleBarHeight)
        .frame(width: Self.sidebarWidth)
        .background(SettingsSurface.fill, in: outline)
        .overlay { outline.strokeBorder(SettingsSurface.edge) }
        .clipShape(outline)
        .padding(8)
    }

    /// The old pane leaves at once and only the island's outline moves on to the new pane; with Reduce
    /// Motion the panes cross-fade instead.
    private var detail: some View {
        ZStack {
            if let pane = selectedPane {
                pane.content
                    .id(pane.id)
                    .transition(reduceMotion ? .opacity : .identity)
            }
        }
        .environment(\.settingsIslandMorph, reduceMotion ? nil : islandMorph)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : nil, value: selectedID)
    }

    /// Runs every pane's `follow` until the window closes.
    private func followPanes() async {
        await withDiscardingTaskGroup { group in
            for follow in panes.map(\.follow) {
                group.addTask { await follow() }
            }
        }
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
}

#Preview {
    SettingsRootView(panes: [
        SettingsPane(id: "general", title: "General", icon: .symbol("gearshape"), tint: .gray, group: .general) {
            Text(verbatim: "General pane").padding()
        },
        SettingsPane(
            id: "music", title: "Music", icon: .symbol("music.note"), tint: .pink, group: .onIsland,
            status: { .needsAccess }
        ) {
            Text(verbatim: "Music pane").padding()
        },
        SettingsPane(
            id: "battery", title: "Battery", icon: .symbol("battery.75percent"), tint: .green, group: .notices,
            status: { .off }
        ) {
            Text(verbatim: "Battery pane").padding()
        },
    ])
}
