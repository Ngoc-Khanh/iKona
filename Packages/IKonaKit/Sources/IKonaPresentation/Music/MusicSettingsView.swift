import IKonaDomain
import SwiftUI

/// The Music pane of the Settings window: the player's accessory button, the quick peek and the media
/// keys.
public struct MusicSettingsView: View {
    public static var title: String { String(localized: "Music", bundle: .module) }
    public static let icon = SettingsIcon.symbol("music.note")
    public static let tint = Color.pink

    @State private var viewModel: MusicSettingsViewModel

    public init(viewModel: MusicSettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("The player shown while music plays.", bundle: .module)
        ) {
            MusicSettingsIslandPreview(quickPeek: viewModel.preferences.quickPeek)
        } content: {
            Section {
                Picker(selection: accessoryBinding) {
                    Text("None", bundle: .module).tag(MusicAccessory.none)
                    Label { Text("Shuffle", bundle: .module) } icon: { Image(systemName: "shuffle") }
                        .tag(MusicAccessory.shuffle)
                } label: {
                    Text("Accessory button", bundle: .module)
                }
            } footer: {
                Text("Shown before the player's controls. It is dimmed when the playing app does not report it.", bundle: .module)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            quickPeekSection
            mediaKeysSection
        }
        .disabled(!viewModel.isLoaded)
        .task { await viewModel.observe() }
    }

    private var quickPeekSection: some View {
        Section {
            Toggle(isOn: binding(\.isEnabled, set: viewModel.setQuickPeekEnabled)) {
                Text("Quick Peek", bundle: .module)
            }
            Toggle(isOn: binding(\.showsOnTrackChange, set: viewModel.setQuickPeekShowsOnTrackChange)) {
                Text("When the track changes", bundle: .module)
            }
            .disabled(!viewModel.preferences.quickPeek.isEnabled)
            LabeledContent {
                Stepper(value: durationBinding, in: MusicSettingsViewModel.quickPeekSecondsRange) {
                    Text(Duration.seconds(viewModel.quickPeekSeconds).formatted(
                        .units(allowed: [.seconds], width: .abbreviated)
                    ))
                    .monospacedDigit()
                }
            } label: {
                Text("Duration", bundle: .module)
            }
            .disabled(!viewModel.preferences.quickPeek.isEnabled || !viewModel.preferences.quickPeek.showsOnTrackChange)
        } footer: {
            Text("Rest the pointer on the artwork of the compact island to see the track. A new track shows itself for the chosen duration.", bundle: .module)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var mediaKeysSection: some View {
        Section {
            Picker(selection: mediaKeyStyleBinding) {
                Text("Classic", bundle: .module).tag(MusicMediaKeyStyle.classic)
                Text("Droplet", bundle: .module).tag(MusicMediaKeyStyle.droplet)
            } label: {
                Text("Skip feedback", bundle: .module)
            }
            Toggle(isOn: showsMediaKeysBinding) {
                Text("Show media keys", bundle: .module)
            }
            if let isGranted = viewModel.isMediaKeyAccessGranted {
                LabeledContent {
                    if isGranted {
                        Label { Text("Allowed", bundle: .module) } icon: { Image(systemName: "checkmark.circle.fill") }
                            .foregroundStyle(.secondary)
                    } else {
                        Button {
                            Task { await viewModel.requestMediaKeyAccess() }
                        } label: {
                            Text("Allow…", bundle: .module)
                        }
                    }
                } label: {
                    Text("Accessibility access", bundle: .module)
                }
                .disabled(!viewModel.preferences.showsMediaKeys)
            }
        } footer: {
            Text("Pressing ⏮ or ⏭ shows feedback on that side of the compact island. iKona needs Accessibility access to see keys pressed in other apps.", bundle: .module)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var mediaKeyStyleBinding: Binding<MusicMediaKeyStyle> {
        Binding(
            get: { viewModel.preferences.mediaKeyStyle },
            set: { style in Task { await viewModel.setMediaKeyStyle(style) } }
        )
    }

    private var showsMediaKeysBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.showsMediaKeys },
            set: { isOn in Task { await viewModel.setShowsMediaKeys(isOn) } }
        )
    }

    private func binding(
        _ keyPath: KeyPath<MusicQuickPeek, Bool>,
        set: @escaping (Bool) async -> Void
    ) -> Binding<Bool> {
        Binding(
            get: { viewModel.preferences.quickPeek[keyPath: keyPath] },
            set: { isOn in Task { await set(isOn) } }
        )
    }

    private var durationBinding: Binding<Int> {
        Binding(
            get: { viewModel.quickPeekSeconds },
            set: { seconds in Task { await viewModel.setQuickPeekDuration(seconds: seconds) } }
        )
    }

    private var accessoryBinding: Binding<MusicAccessory> {
        Binding(
            get: { viewModel.selectedAccessory },
            set: { accessory in Task { await viewModel.setAccessory(accessory) } }
        )
    }
}

#if DEBUG
#Preview {
    MusicSettingsView(viewModel: MusicPreviewSupport.settingsViewModel())
        .frame(width: 530, height: 560)
}
#endif
