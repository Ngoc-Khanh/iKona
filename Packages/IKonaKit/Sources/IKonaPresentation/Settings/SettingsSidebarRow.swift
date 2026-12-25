import SwiftUI

/// A pane in the Settings sidebar: its tile and name, then the feature's status. An orange dot marks a
/// feature that lacks access it needs.
struct SettingsSidebarRow: View {
    let pane: SettingsPane

    var body: some View {
        let status = pane.status()
        Label {
            HStack(spacing: 6) {
                Text(verbatim: pane.title)
                Spacer(minLength: 0)
                Group {
                    if status == .needsAccess {
                        Circle()
                            .fill(.orange)
                            .frame(width: 7, height: 7)
                    } else if status == .off {
                        Text("Off", bundle: .module)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityHidden(true)
            }
        } icon: {
            SettingsIconTile(icon: pane.icon, tint: pane.tint)
        }
        // VoiceOver reads the status as the row's value: "Sound, Off".
        .accessibilityValue(value(for: status))
    }

    private func value(for status: SettingsPaneStatus?) -> Text {
        switch status {
        case .off: Text("Off", bundle: .module)
        case .needsAccess: Text("Needs access", bundle: .module)
        case nil: Text(verbatim: "")
        }
    }
}

#Preview {
    List {
        ForEach(["on", "off", "access"], id: \.self) { id in
            SettingsSidebarRow(pane: SettingsPane(
                id: id, title: "Music", icon: .symbol("music.note"), tint: .pink, group: .onIsland,
                status: { id == "off" ? .off : id == "access" ? .needsAccess : nil }
            ) { EmptyView() })
        }
    }
    .listStyle(.sidebar)
    .frame(width: 200, height: 130)
}
