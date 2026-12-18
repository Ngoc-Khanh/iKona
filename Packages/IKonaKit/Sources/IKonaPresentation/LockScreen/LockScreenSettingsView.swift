import IKonaDomain
import SwiftUI

/// The Lock Screen pane of the Settings window.
public struct LockScreenSettingsView: View {
    public static var title: String { String(localized: "Lock Screen", bundle: .module) }
    public static let icon = SettingsIcon.symbol("lock.fill")
    public static let tint = Color(white: 0.3)

    @State private var viewModel: LockScreenSettingsViewModel

    public init(viewModel: LockScreenSettingsViewModel) {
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
                Text("The island shows a lock while your Mac is locked and opens it when you unlock.", bundle: .module)
                    .foregroundStyle(.secondary)
            }
        }
        .disabled(!viewModel.isLoaded)
        .task { await viewModel.observe() }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { viewModel.preferences.isEnabled },
            set: { value in Task { await viewModel.setEnabled(value) } }
        )
    }
}

#if DEBUG
#Preview {
    LockScreenSettingsView(viewModel: LockScreenPreviewSupport.settingsViewModel())
        .frame(width: 530, height: 560)
}
#endif
