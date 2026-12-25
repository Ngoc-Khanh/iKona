import IKonaDomain
import SwiftUI

/// The Island pane of Settings: how the island looks, how it opens and on which screen.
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
                SettingsExpandedIsland(surface: surface(for: appearance)) { IslandSettingsSample() }
            }
        } content: {
            if viewModel.showsAppearancePicker { lookSection }
            openingSection
            displaySection
        }
        .disabled(!viewModel.isLoaded)
    }

    private var lookSection: some View {
        Section {
            SettingsChoiceCards(
                Text("Look when open", bundle: .module), options: viewModel.availableAppearances,
                selection: appearanceBinding, title: appearanceTitle
            ) { appearance in
                IslandSettingsScene(surface: surface(for: appearance))
            }
        } header: {
            Text("Look when open", bundle: .module)
        }
    }

    private var openingSection: some View {
        Section {
            Picker(selection: expandsOnHoverBinding) {
                Text("Point at it", bundle: .module).tag(true)
                Text("Click it", bundle: .module).tag(false)
            } label: {
                SettingsRowLabel(Text("How it opens", bundle: .module))
            }
            SettingsDurationSlider(
                seconds: hoverDelayBinding, in: IslandSettingsViewModel.hoverDelaySecondsRange,
                step: IslandSettingsViewModel.hoverDelayStepSeconds, label: Text("Wait before opening", bundle: .module),
                onEditingEnded: { Task { await viewModel.commitHoverDelay() } }
            )
            .disabled(!viewModel.preferences.expandsOnHover)
            Toggle(isOn: playsHapticFeedbackBinding) {
                SettingsRowLabel(
                    Text("Feel a tap in the trackpad", bundle: .module),
                    detail: Text("When the pointer reaches the island. Needs a Force Touch trackpad.", bundle: .module)
                )
            }
        }
    }

    private var displaySection: some View {
        Section {
            Picker(selection: displayBinding) {
                Text("Automatic", bundle: .module).tag(IslandDisplay.automatic)
                Text("Main display", bundle: .module).tag(IslandDisplay.mainDisplay)
                if viewModel.offersAllDisplays {
                    Text("All displays", bundle: .module).tag(IslandDisplay.all)
                }
                if !viewModel.listedDisplays.isEmpty {
                    Divider()
                    ForEach(viewModel.listedDisplays) { display in
                        Text(verbatim: display.name).tag(IslandDisplay.specific(display))
                    }
                }
            } label: {
                SettingsRowLabel(
                    Text("Which screen", bundle: .module),
                    detail: viewModel.isSelectedDisplayMissing
                        ? Text("This display is not connected. The island uses Automatic until you plug it in.", bundle: .module)
                        : nil
                )
            }
        }
    }

    private func appearanceTitle(_ appearance: IslandAppearance) -> Text {
        switch appearance {
        case .default: Text("Solid", bundle: .module)
        case .clear: Text("Clear", bundle: .module)
        case .glass: Text("Glass", bundle: .module)
        }
    }

    private var appearance: IslandAppearance {
        viewModel.preferences.appearance.resolved(in: Set(viewModel.availableAppearances))
    }

    private func surface(for appearance: IslandAppearance) -> SettingsIslandSurface {
        switch appearance {
        case .default: .solid
        case .clear: .clear
        case .glass: .glass
        }
    }

    private var displayBinding: Binding<IslandDisplay> {
        Binding(
            get: { viewModel.selectedDisplay },
            set: { display in Task { await viewModel.setDisplay(display) } }
        )
    }

    private var appearanceBinding: Binding<IslandAppearance?> {
        Binding(
            get: { appearance },
            set: { appearance in
                if let appearance { Task { await viewModel.setAppearance(appearance) } }
            }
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

private struct PreviewObserveDisplaysUseCase: ObserveConnectedDisplaysUseCase {
    func execute(_ command: Void) async throws -> ObserveConnectedDisplaysResult {
        ObserveConnectedDisplaysResult(displays: AsyncStream {
            $0.yield([ConnectedDisplay(id: "built-in", name: "Color LCD"), ConnectedDisplay(id: "desk", name: "Studio Display")])
        })
    }
}

#Preview {
    let viewModel = IslandSettingsViewModel(
        observeIslandPreferencesUseCase: PreviewObservePreferencesUseCase(),
        updateIslandPreferencesUseCase: PreviewUpdatePreferencesUseCase(),
        observeConnectedDisplaysUseCase: PreviewObserveDisplaysUseCase(),
        availableAppearances: [.default, .clear, .glass]
    )
    IslandSettingsView(viewModel: viewModel)
        .frame(width: 560, height: 680)
        .task { await viewModel.observe() }
}
#endif

#Preview("Sample") {
    SettingsExpandedIsland(surface: .solid) { IslandSettingsSample() }
        .padding()
}
