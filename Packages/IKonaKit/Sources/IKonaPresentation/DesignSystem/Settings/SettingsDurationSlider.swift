import SwiftUI

/// The slider every pane uses for a time in seconds.
public struct SettingsDurationSlider: View {
    @Binding private var seconds: Double
    private let range: ClosedRange<Double>
    private let step: Double
    private let label: Text
    private let onEditingEnded: () -> Void

    /// Without a label it is how long a notice stays on screen. `onEditingEnded` runs when the user lets go,
    /// for a value saved only then.
    public init(
        seconds: Binding<Double>, in range: ClosedRange<Double>, step: Double, label: Text? = nil,
        onEditingEnded: @escaping () -> Void = {}
    ) {
        _seconds = seconds
        self.range = range
        self.step = step
        self.label = label ?? Text("Stays on screen for", bundle: .module)
        self.onEditingEnded = onEditingEnded
    }

    public var body: some View {
        SettingsValueSlider(
            value: $seconds, in: range, step: step, valueText: SettingsDurationText.text(seconds),
            onEditingEnded: onEditingEnded
        ) {
            label
        }
    }
}

#Preview {
    @Previewable @State var seconds = 1.5
    Form { SettingsDurationSlider(seconds: $seconds, in: 0.5...3, step: 0.1) }
        .formStyle(.grouped)
}
