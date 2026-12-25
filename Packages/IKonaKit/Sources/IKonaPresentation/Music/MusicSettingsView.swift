import IKonaDomain
import SwiftUI

/// The Music pane of the Settings window: the player, the song's name and skipping songs.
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
            if viewModel.needsMediaKeyAccess {
                SettingsAccessBanner(
                    title: Text("iKona needs Accessibility access", bundle: .module),
                    reason: Text("Without it, iKona cannot see ⏮ and ⏭ pressed in other apps.", bundle: .module),
                    action: viewModel.requestMediaKeyAccess
                )
            }
            playerSection
            songNameSection
            mediaKeysSection
        }
        .disabled(!viewModel.isLoaded)
    }

    private var playerSection: some View {
        Section {
            Picker(selection: accessoryBinding) {
                ForEach(MusicSettingsViewModel.accessories, id: \.self) { accessory in
                    accessory == .shuffle ? Text("Shuffle", bundle: .module) : Text("None", bundle: .module)
                }
            } label: {
                SettingsRowLabel(Text("Extra button", bundle: .module))
            }
            Toggle(isOn: followsAudioBinding) {
                SettingsRowLabel(
                    Text("Bars move with the music", bundle: .module),
                    detail: Text("macOS asks to allow System Audio Recording and shows a purple dot while music plays. Nothing is saved or sent.", bundle: .module)
                )
            }
        } header: {
            Text("Player", bundle: .module)
        } footer: {
            Text("Shuffle is dimmed when the app that plays does not support it.", bundle: .module)
                .foregroundStyle(.secondary)
        }
    }

    private var songNameSection: some View {
        let quickPeek = viewModel.preferences.quickPeek
        return Section {
            Toggle(isOn: binding(\.isEnabled, set: viewModel.setQuickPeekEnabled)) {
                SettingsRowLabel(Text("Show the song name when you point at the cover", bundle: .module))
            }
            Group {
                Toggle(isOn: binding(\.showsOnTrackChange, set: viewModel.setQuickPeekShowsOnTrackChange)) {
                    SettingsRowLabel(Text("Also when the song changes", bundle: .module))
                }
                SettingsDurationSlider(seconds: durationBinding, in: Self.durationRange, step: 1)
                    .disabled(!quickPeek.showsOnTrackChange)
            }
            .disabled(!quickPeek.isEnabled)
        } header: {
            Text("Song name", bundle: .module)
        }
    }

    private var mediaKeysSection: some View {
        Section {
            Toggle(isOn: showsMediaKeysBinding) {
                Text("Show when you press ⏮ or ⏭", bundle: .module)
            }
            SettingsChoiceCards(
                Text("How a skip looks", bundle: .module), options: [MusicMediaKeyStyle.classic, .droplet],
                selection: mediaKeyStyleBinding,
                title: { $0 == .classic ? Text("On the island", bundle: .module) : Text("Droplet", bundle: .module) }
            ) { style in
                MusicSettingsScene(style: style)
            }
        } header: {
            Text("Skipping songs", bundle: .module)
        }
    }

    private static let durationRange = Double(MusicSettingsViewModel.quickPeekSecondsRange.lowerBound)
        ... Double(MusicSettingsViewModel.quickPeekSecondsRange.upperBound)

    private var mediaKeyStyleBinding: Binding<MusicMediaKeyStyle?> {
        Binding(
            get: { viewModel.preferences.mediaKeyStyle },
            set: { style in
                if let style { Task { await viewModel.setMediaKeyStyle(style) } }
            }
        )
    }

    private var followsAudioBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.followsAudio },
            set: { isOn in Task { await viewModel.setFollowsAudio(isOn) } }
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

    private var durationBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.quickPeekSeconds) },
            set: { seconds in Task { await viewModel.setQuickPeekDuration(seconds: Int(seconds.rounded())) } }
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
    let viewModel = MusicPreviewSupport.settingsViewModel()
    MusicSettingsView(viewModel: viewModel)
        .frame(width: 560, height: 680)
        .task { await viewModel.observe() }
}
#endif
