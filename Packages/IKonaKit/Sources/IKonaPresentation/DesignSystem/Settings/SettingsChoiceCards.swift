import SwiftUI

/// A choice of two or three shown as pictures, each with its name below and a ring around the chosen one.
/// The keyboard and VoiceOver treat the row as one radio group.
public struct SettingsChoiceCards<Value: Hashable, Picture: View>: View {
    private let label: Text
    private let options: [Value]
    @Binding private var selection: Value?
    private let title: (Value) -> Text
    private let detail: (Value) -> Text?
    private let picture: (Value) -> Picture

    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - label: names the choice for VoiceOver; the section header names it on screen.
    ///   - selection: `nil` when none of the cards is the current value.
    ///   - detail: a second, quieter line under a name.
    ///   - picture: usually a `SettingsScene`.
    public init(
        _ label: Text, options: [Value], selection: Binding<Value?>,
        title: @escaping (Value) -> Text, detail: @escaping (Value) -> Text? = { _ in nil },
        @ViewBuilder picture: @escaping (Value) -> Picture
    ) {
        self.label = label
        self.options = options
        _selection = selection
        self.title = title
        self.detail = detail
        self.picture = picture
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ForEach(options, id: \.self, content: card)
        }
        .focusable(isEnabled, interactions: .activate)
        .onMoveCommand(perform: move)
        .accessibilityRepresentation { radioGroup }
        .padding(.vertical, 4)
        .settingsDimsWhenDisabled()
    }

    private func card(_ option: Value) -> some View {
        let isSelected = selection == option
        let outline = RoundedRectangle(cornerRadius: SettingsSurface.pictureRadius, style: .continuous)
        return Button {
            selection = option
        } label: {
            VStack(spacing: 6) {
                picture(option)
                    .frame(maxWidth: .infinity)
                    .clipShape(outline)
                    .overlay {
                        outline.strokeBorder(
                            isSelected ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: isSelected ? 2.5 : 1
                        )
                    }
                VStack(spacing: 1) {
                    title(option)
                        .font(.callout.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? .primary : .secondary)
                    detail(option)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    private var radioGroup: some View {
        Picker(selection: $selection) {
            ForEach(options, id: \.self) { option in
                title(option)
                    .accessibilityHint(detail(option) ?? Text(verbatim: ""))
                    .tag(Optional(option))
            }
        } label: {
            label
        }
        .pickerStyle(.radioGroup)
        .accessibilityLabel(label)
    }

    private func move(_ direction: MoveCommandDirection) {
        guard direction == .left || direction == .right,
              let option = SettingsChoiceMove.neighbour(of: selection, in: options, forward: direction == .right)
        else { return }
        selection = option
    }
}

#Preview {
    @Previewable @State var selection: String? = "Clear"
    Form {
        SettingsChoiceCards(
            Text(verbatim: "Look"), options: ["Solid", "Clear", "Glass"], selection: $selection,
            title: { Text(verbatim: $0) }, detail: { $0 == "Glass" ? Text(verbatim: "Blurs what is behind") : nil }
        ) { _ in
            SettingsScene { SettingsSceneIsland(width: 70, height: 34) { SettingsSceneCover() } }
        }
        SettingsChoiceCards(
            Text(verbatim: "Button"), options: ["None", "Shuffle"], selection: .constant(nil),
            title: { Text(verbatim: $0) }
        ) { _ in
            SettingsScene { SettingsSceneIsland(width: 70, height: 34) }
        }
        .disabled(true)
    }
    .formStyle(.grouped)
    .frame(width: 540, height: 360)
}
