import SwiftUI

/// The frame every Settings pane shares: a header with the pane's tile, title, summary and optional master
/// switch, an optional live preview of the island, then the pane's form sections. The header and preview
/// stay put while the sections scroll, so a change below shows on the preview at once.
public struct SettingsPage<Preview: View, Content: View>: View {
    private let title: String
    private let icon: SettingsIcon
    private let tint: Color
    private let summary: Text
    private let masterSwitch: (isOn: Binding<Bool>, label: Text)?
    private let preview: Preview
    private let content: Content

    /// A pane whose feature can be switched off from the header. `switchLabel` names the switch for
    /// VoiceOver.
    public init(
        title: String, icon: SettingsIcon, tint: Color, summary: Text,
        isOn: Binding<Bool>, switchLabel: Text,
        @ViewBuilder preview: () -> Preview, @ViewBuilder content: () -> Content
    ) {
        self.init(
            title: title, icon: icon, tint: tint, summary: summary,
            masterSwitch: (isOn, switchLabel), preview: preview(), content: content()
        )
    }

    /// A pane without a master switch.
    public init(
        title: String, icon: SettingsIcon, tint: Color, summary: Text,
        @ViewBuilder preview: () -> Preview, @ViewBuilder content: () -> Content
    ) {
        self.init(
            title: title, icon: icon, tint: tint, summary: summary,
            masterSwitch: nil, preview: preview(), content: content()
        )
    }

    private init(
        title: String, icon: SettingsIcon, tint: Color, summary: Text,
        masterSwitch: (isOn: Binding<Bool>, label: Text)?, preview: Preview, content: Content
    ) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.summary = summary
        self.masterSwitch = masterSwitch
        self.preview = preview
        self.content = content
    }

    public var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                header
                if Preview.self != EmptyView.self {
                    preview
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            // Over the sections, for a preview island that reaches below its stage while it changes shape.
            .zIndex(1)
            Form { content.listRowBackground(Rectangle().fill(SettingsSurface.fill)) }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            SettingsIconTile(icon: icon, tint: tint, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: title)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                summary
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 12)
            if let masterSwitch {
                Toggle(isOn: masterSwitch.isOn) { masterSwitch.label }
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .contain)
    }
}

extension SettingsPage where Preview == EmptyView {
    /// A pane with neither a preview nor a master switch.
    init(
        title: String, icon: SettingsIcon, tint: Color, summary: Text, @ViewBuilder content: () -> Content
    ) {
        self.init(title: title, icon: icon, tint: tint, summary: summary, preview: { EmptyView() },
                  content: content)
    }
}

#Preview {
    @Previewable @State var isOn = true
    SettingsPage(
        title: "Battery", icon: .symbol("battery.75percent"), tint: .green,
        summary: Text(verbatim: "Notices when charging or the battery runs low."),
        isOn: $isOn, switchLabel: Text(verbatim: "Show battery notices")
    ) {
        SettingsPreviewStage(isActive: isOn) {
            SettingsCompactIsland { Image(systemName: "battery.75percent") } trailing: { Text(verbatim: "75%") }
        }
    } content: {
        Section { Toggle(isOn: .constant(true)) { Text(verbatim: "Warn on low battery") } }
    }
    .frame(width: 520, height: 520)
}
