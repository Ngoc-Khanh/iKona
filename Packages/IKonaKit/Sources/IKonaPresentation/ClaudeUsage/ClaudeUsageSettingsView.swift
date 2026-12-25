import IKonaDomain
import IKonaApplication
import SwiftUI

/// The Claude pane of the Settings window.
public struct ClaudeUsageSettingsView: View {
    /// A product name, so never translated.
    public static let title = "Claude"
    public static let icon = SettingsIcon.image(ImageResource(name: "clawd", bundle: .module))
    /// Dark like the island, so the orange mascot stands out.
    public static let tint = Color(white: 0.14)

    @State private var viewModel: ClaudeUsageSettingsViewModel

    public init(viewModel: ClaudeUsageSettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("Your Claude Code usage limits at a glance.", bundle: .module),
            isOn: isEnabledBinding, switchLabel: Text("Show usage limits", bundle: .module)
        ) {
            SettingsPreviewStage(isActive: viewModel.preferences.isEnabled) {
                SettingsCompactIsland {
                    ClaudeUsageMascot(pose: .working, height: 14)
                } trailing: {
                    ClaudeUsageRing(fraction: 0.42, level: .normal)
                        .scaleEffect(0.8)
                }
            }
        } content: {
            Section {
                Toggle(isOn: isPinnedBinding) {
                    SettingsRowLabel(
                        Text("Keep on the island", bundle: .module),
                        detail: Text("While Claude Code is in use, with an alert at 75% and 90%. When off, open it with ⌃⌥⌘U or from the menu bar.", bundle: .module)
                    )
                }
            }
            .disabled(!viewModel.preferences.isEnabled)
            Section {
                Text("iKona runs Claude Code to read your limits: about once a minute while pinned and in use, otherwise only when you open them. iKona never reads your sign-in.", bundle: .module)
                    .foregroundStyle(.secondary)
                if let errorMessage = viewModel.errorMessage {
                    Label {
                        Text(verbatim: errorMessage)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .disabled(!viewModel.isLoaded)
    }

    private var isPinnedBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.isPinned },
            set: { isOn in Task { await viewModel.setPinned(isOn) } }
        )
    }

    private var isEnabledBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.isEnabled },
            set: { isOn in Task { await viewModel.setEnabled(isOn) } }
        )
    }
}

#if DEBUG
#Preview {
    let viewModel = ClaudeUsagePreviewSupport.settingsViewModel()
    ClaudeUsageSettingsView(viewModel: viewModel)
        .frame(width: 560, height: 680)
        .task { await viewModel.observe() }
}
#endif
