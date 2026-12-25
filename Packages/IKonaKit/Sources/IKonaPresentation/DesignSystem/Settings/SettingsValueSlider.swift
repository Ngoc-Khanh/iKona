import SwiftUI

/// A labelled slider with its value beside it, for durations and thresholds.
public struct SettingsValueSlider<Label: View>: View {
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double
    private let valueText: String
    private let onEditingEnded: () -> Void
    private let label: Label

    /// `onEditingEnded` runs when the user lets go, for a value saved only then.
    public init(
        value: Binding<Double>, in range: ClosedRange<Double>, step: Double, valueText: String,
        onEditingEnded: @escaping () -> Void = {}, @ViewBuilder label: () -> Label
    ) {
        _value = value
        self.range = range
        self.step = step
        self.valueText = valueText
        self.onEditingEnded = onEditingEnded
        self.label = label()
    }

    public var body: some View {
        LabeledContent {
            HStack {
                Slider(value: steppedValue, in: range) { label } onEditingChanged: { isEditing in
                    if !isEditing { onEditingEnded() }
                }
                .labelsHidden()
                .frame(width: 160)
                .accessibilityValue(Text(verbatim: valueText))
                Text(verbatim: valueText)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 48, alignment: .trailing)
                    .settingsDimsWhenDisabled()
                    .accessibilityHidden(true)
            }
        } label: {
            label.settingsDimsWhenDisabled()
        }
    }

    /// Snaps here instead of giving the slider a step, which would draw a tick for every value.
    private var steppedValue: Binding<Double> {
        Binding(
            get: { value },
            set: { newValue in
                let stepped = min(max((newValue / step).rounded() * step, range.lowerBound), range.upperBound)
                if stepped != value { value = stepped }
            }
        )
    }
}

#Preview {
    @Previewable @State var seconds = 1.5
    Form {
        SettingsValueSlider(value: $seconds, in: 0.5...3, step: 0.1, valueText: SettingsDurationText.text(seconds)) {
            Text(verbatim: "Duration")
        }
    }
    .formStyle(.grouped)
}
