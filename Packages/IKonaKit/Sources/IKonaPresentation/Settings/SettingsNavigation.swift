/// How the Settings sidebar orders its panes and which one it opens on.
enum SettingsNavigation {
    struct Section: Identifiable {
        let group: SettingsPaneGroup
        let panes: [SettingsPane]

        var id: SettingsPaneGroup { group }
    }

    /// The panes under their groups, in the groups' order; a pane keeps its place within its group.
    static func sections(of panes: [SettingsPane]) -> [Section] {
        SettingsPaneGroup.allCases.compactMap { group in
            let members = panes.filter { $0.group == group }
            return members.isEmpty ? nil : Section(group: group, panes: members)
        }
    }

    /// The pane last shown when it still exists, otherwise the first pane in the sidebar.
    static func selectedID(stored: String, in panes: [SettingsPane]) -> String? {
        if panes.contains(where: { $0.id == stored }) { return stored }
        return sections(of: panes).first?.panes.first?.id
    }
}
