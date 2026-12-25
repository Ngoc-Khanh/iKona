import IKonaDomain
import SwiftUI

/// The Lock Screen pane of the Settings window.
public struct LockScreenSettingsView: View {
    public static var title: String { String(localized: "Lock Screen", bundle: .module) }
    public static let icon = SettingsIcon.symbol("lock.fill")
    public static let tint = Color(white: 0.3)

    @State private var viewModel: LockScreenSettingsViewModel
    private let featureSections: AnyView

    /// - Parameter featureSections: form sections of other features that show something on the lock screen,
    ///   put in by the app so this pane need not know them.
    public init(viewModel: LockScreenSettingsViewModel, featureSections: AnyView = AnyView(EmptyView())) {
        self.featureSections = featureSections
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("A lock on the island while your Mac is locked.", bundle: .module),
            isOn: enabledBinding, switchLabel: Text("Show lock icon on the lock screen", bundle: .module)
        ) {
            SettingsPreviewStage(isActive: viewModel.preferences.isEnabled) {
                SettingsCompactIsland {
                    LockScreenLockIcon(isLocked: true, scale: 0.8)
                } trailing: {
                    EmptyView()
                }
            }
        } content: {
            Section {
                Toggle(isOn: soundsBinding) {
                    SettingsRowLabel(Text("Play a sound when locking and unlocking", bundle: .module))
                }
            }
            .disabled(!viewModel.preferences.isEnabled)
            featureSections
        }
        .disabled(!viewModel.isLoaded)
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.isEnabled },
            set: { value in Task { await viewModel.setEnabled(value) } }
        )
    }

    private var soundsBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.playsSounds },
            set: { value in Task { await viewModel.setPlaysSounds(value) } }
        )
    }
}

#if DEBUG
#Preview {
    let viewModel = LockScreenPreviewSupport.settingsViewModel()
    LockScreenSettingsView(viewModel: viewModel)
        .frame(width: 560, height: 680)
        .task { await viewModel.observe() }
}
#endif
