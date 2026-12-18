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
            BatterySettingsIslandPreview(preferences: preferences)
        } content: {
            Section {
                SettingsValueSlider(
                    value: durationBinding, in: 0.5...5, step: 0.5,
                    valueText: String(format: String(localized: "%.1f s", bundle: .module), viewModel.durationSeconds)
                ) {
                    Text("Duration", bundle: .module)
                }
            } footer: {
                Text("Notices appear only when something changes: plugging in, falling to the threshold, or turning on Low Power Mode.", bundle: .module)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .disabled(!preferences.isEnabled)
            Section {
                Toggle(isOn: binding(preferences.warnsOnLowBattery, set: viewModel.setWarnsOnLowBattery)) {
                    Text("Warn on low battery", bundle: .module)
                }
                SettingsValueSlider(
                    value: thresholdBinding, in: 5...50, step: 5,
                    valueText: String(localized: "\(preferences.lowBatteryThreshold)%", bundle: .module)
                ) {
                    Text("Threshold", bundle: .module)
                }
                .disabled(!preferences.warnsOnLowBattery)
                Toggle(isOn: binding(preferences.playsSoundOnLowBattery, set: viewModel.setPlaysSoundOnLowBattery)) {
                    Text("Play a sound", bundle: .module)
                }
                .disabled(!preferences.warnsOnLowBattery)
                Toggle(isOn: binding(preferences.notifiesOnLowPowerMode, set: viewModel.setNotifiesOnLowPowerMode)) {
                    Text("Notify when Low Power Mode turns on", bundle: .module)
                }
            } header: {
                Text("Notices", bundle: .module)
            }
            .disabled(!preferences.isEnabled)
            Section {
                Toggle(isOn: binding(preferences.hidesLabel, set: viewModel.setHidesLabel)) {
                    Text("Hide label", bundle: .module)
                }
                Toggle(isOn: binding(preferences.hidesPercentage, set: viewModel.setHidesPercentage)) {
                    Text("Hide percentage", bundle: .module)
                }
            } header: {
                Text("Appearance", bundle: .module)
            }
            .disabled(!preferences.isEnabled)
        }
        .disabled(!viewModel.isLoaded)
        .task { await viewModel.observe() }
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
    BatterySettingsView(viewModel: BatteryPreviewSupport.settingsViewModel())
        .frame(width: 530, height: 560)
}
#endif
