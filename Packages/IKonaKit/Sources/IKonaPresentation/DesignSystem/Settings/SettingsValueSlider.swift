import SwiftUI

/// A labelled slider with its value in a monospaced badge, for durations and thresholds.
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
                Slider(value: $value, in: range, step: step) { isEditing in
                    if !isEditing { onEditingEnded() }
                }
                .labelsHidden()
                Text(verbatim: valueText)
                    .monospacedDigit()
                    .frame(minWidth: 36)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.quaternary, in: Capsule())
            }
        } label: {
            label
        }
    }
}

#Preview {
    @Previewable @State var seconds = 1.5
    Form {
        SettingsValueSlider(value: $seconds, in: 0.5...3, step: 0.1, valueText: "\(seconds) s") {
            Text(verbatim: "Duration")
        }
    }
    .formStyle(.grouped)
}
