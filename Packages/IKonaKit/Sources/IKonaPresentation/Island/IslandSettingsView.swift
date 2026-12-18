import IKonaDomain
import SwiftUI

/// The Island pane of Settings: display, appearance, hover and haptic feedback.
public struct IslandSettingsView: View {
    public static var title: String { String(localized: "Island", bundle: .module) }
    public static let icon = SettingsIcon.symbol("capsule.fill")
    public static let tint = Color.indigo

    @State private var viewModel: IslandSettingsViewModel

    public init(viewModel: IslandSettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("How the island looks and opens.", bundle: .module)
        ) {
            SettingsPreviewStage {
                SettingsExpandedIsland(surface: surface) { IslandSettingsSample() }
            }
        } content: {
            Section {
                Picker(selection: displayBinding) {
                    Text("Automatic", bundle: .module).tag(IslandDisplay.automatic)
                    Text("Main display", bundle: .module).tag(IslandDisplay.mainDisplay)
                } label: {
                    Text("Display", bundle: .module)
                }
                if viewModel.showsAppearancePicker {
                    Picker(selection: appearanceBinding) {
                        ForEach(viewModel.availableAppearances, id: \.self) { appearance in
                            appearanceTitle(appearance).tag(appearance)
                        }
                    } label: {
                        Text("Expanded appearance", bundle: .module)
                    }
                }
            } header: {
                Text("Appearance", bundle: .module)
            }
            Section {
                Toggle(isOn: expandsOnHoverBinding) {
                    Text("Expand on hover", bundle: .module)
                }
                SettingsValueSlider(
                    value: hoverDelayBinding,
                    in: IslandSettingsViewModel.hoverDelaySecondsRange,
                    step: IslandSettingsViewModel.hoverDelayStepSeconds,
                    valueText: Duration.seconds(viewModel.hoverDelaySeconds).formatted(
                        .units(allowed: [.seconds], width: .abbreviated, fractionalPart: .show(length: 1))
                    ),
                    onEditingEnded: { Task { await viewModel.commitHoverDelay() } }
                ) {
                    Text("Hover delay", bundle: .module)
                }
                .disabled(!viewModel.preferences.expandsOnHover)
                if !viewModel.preferences.expandsOnHover {
                    Text("Click the island to expand it.", bundle: .module)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Opening", bundle: .module)
            }
            Section {
                Toggle(isOn: playsHapticFeedbackBinding) {
                    Text("Haptic feedback", bundle: .module)
                    Text("Taps a Force Touch trackpad when the pointer reaches the island.", bundle: .module)
                }
            } header: {
                Text("Feedback", bundle: .module)
            }
        }
        .disabled(!viewModel.isLoaded)
        .task { await viewModel.observe() }
    }

    private func appearanceTitle(_ appearance: IslandAppearance) -> Text {
        switch appearance {
        case .default: Text("Default", bundle: .module)
        case .clear: Text("Clear", bundle: .module)
        case .glass: Text("Glass", bundle: .module)
        }
    }

    private var surface: SettingsIslandSurface {
        switch viewModel.preferences.appearance.resolved(in: Set(viewModel.availableAppearances)) {
        case .default: .solid
        case .clear: .clear
        case .glass: .glass
        }
    }

    private var displayBinding: Binding<IslandDisplay> {
        Binding(
            get: { viewModel.preferences.display },
            set: { display in Task { await viewModel.setDisplay(display) } }
        )
    }

    private var appearanceBinding: Binding<IslandAppearance> {
        Binding(
            get: { viewModel.preferences.appearance.resolved(in: Set(viewModel.availableAppearances)) },
            set: { appearance in Task { await viewModel.setAppearance(appearance) } }
        )
    }

    private var expandsOnHoverBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.expandsOnHover },
            set: { isOn in Task { await viewModel.setExpandsOnHover(isOn) } }
        )
    }

    private var playsHapticFeedbackBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.playsHapticFeedback },
            set: { isOn in Task { await viewModel.setPlaysHapticFeedback(isOn) } }
        )
    }

    private var hoverDelayBinding: Binding<Double> {
        Binding(
            get: { viewModel.hoverDelaySeconds },
            set: { viewModel.previewHoverDelay(seconds: $0) }
        )
    }
}

/// Stand-in content for the open island in the preview: an artwork tile beside two lines of text.
private struct IslandSettingsSample: View {
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(.white.opacity(0.85)).frame(width: 120, height: 7)
                Capsule().fill(.white.opacity(0.45)).frame(width: 80, height: 7)
                Capsule().fill(.white.opacity(0.25)).frame(height: 3).padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
import IKonaApplication

private struct PreviewObservePreferencesUseCase: ObserveIslandPreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveIslandPreferencesResult {
        ObserveIslandPreferencesResult(preferences: AsyncStream { $0.yield(.default) })
    }
}

private struct PreviewUpdatePreferencesUseCase: UpdateIslandPreferencesUseCase {
    func execute(_ command: UpdateIslandPreferencesCommand) async throws {}
}

#Preview {
    IslandSettingsView(viewModel: IslandSettingsViewModel(
        observeIslandPreferencesUseCase: PreviewObservePreferencesUseCase(),
        updateIslandPreferencesUseCase: PreviewUpdatePreferencesUseCase(),
        availableAppearances: [.default, .clear, .glass]
    ))
    .frame(width: 530, height: 560)
}
#endif

#Preview("Sample") {
    SettingsExpandedIsland(surface: .solid) { IslandSettingsSample() }
        .padding()
}
