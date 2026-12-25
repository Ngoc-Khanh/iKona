import IKonaDomain
import SwiftUI

/// The Battery pane of the Settings window.
public struct BatterySettingsView: View {
    public static var title: String { String(localized: "Battery", bundle: .module) }
    public static let icon = SettingsIcon.symbol("battery.100percent")
    public static let tint = Color.green

    @State private var viewModel: BatterySettingsViewModel

    public init(viewModel: BatterySettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        let preferences = viewModel.preferences
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("Notices when charging or the battery runs low.", bundle: .module),
            isOn: binding(preferences.isEnabled, set: viewModel.setEnabled),
            switchLabel: Text("Show battery notices", bundle: .module)
        ) {
            BatterySettingsIslandPreview(isActive: preferences.isEnabled)
        } content: {
            Section {
                Toggle(isOn: binding(preferences.warnsOnLowBattery, set: viewModel.setWarnsOnLowBattery)) {
                    SettingsRowLabel(Text("Warn when the battery is low", bundle: .module))
                }
                SettingsValueSlider(
                    value: thresholdBinding, in: 5...50, step: 5,
                    valueText: String(localized: "\(preferences.lowBatteryThreshold)%", bundle: .module)
                ) {
                    HStack(spacing: 10) {
                        Text("Warn at", bundle: .module)
                        BatteryGlyph(
                            level: Double(preferences.lowBatteryThreshold) / 100,
                            fill: preferences.lowBatteryThreshold > 20 ? .orange : .red, shell: .primary.opacity(0.18)
                        )
                    }
                }
                .disabled(!preferences.warnsOnLowBattery)
                Toggle(isOn: binding(preferences.playsSoundOnLowBattery, set: viewModel.setPlaysSoundOnLowBattery)) {
                    SettingsRowLabel(Text("Play a sound", bundle: .module))
                }
                .disabled(!preferences.warnsOnLowBattery)
            }
            .disabled(!preferences.isEnabled)
            Section {
                Toggle(isOn: binding(preferences.notifiesOnLowPowerMode, set: viewModel.setNotifiesOnLowPowerMode)) {
                    SettingsRowLabel(Text("Tell you when Low Power Mode turns on", bundle: .module))
                }
                SettingsDurationSlider(seconds: durationBinding, in: 0.5...5, step: 0.5)
            } footer: {
                Text("You also see a notice when you plug in and when macOS knows the time to full.", bundle: .module)
                    .foregroundStyle(.secondary)
            }
            .disabled(!preferences.isEnabled)
        }
        .disabled(!viewModel.isLoaded)
    }

    private var durationBinding: Binding<Double> {
        Binding(get: { viewModel.durationSeconds }, set: { value in Task { await viewModel.setDuration(seconds: value) } })
    }

    private var thresholdBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.preferences.lowBatteryThreshold) },
            set: { value in Task { await viewModel.setLowBatteryThreshold(Int(value.rounded())) } }
        )
    }

    private func binding(_ value: Bool, set: @escaping (Bool) async -> Void) -> Binding<Bool> {
        Binding(get: { value }, set: { next in Task { await set(next) } })
    }
}

#if DEBUG
#Preview {
    let viewModel = BatteryPreviewSupport.settingsViewModel()
    BatterySettingsView(viewModel: viewModel)
        .frame(width: 560, height: 680)
        .task { await viewModel.observe() }
}
#endif
