import SwiftUI

/// The text of a row in Settings: its name and, where the name is not enough, a quieter line below. It fades
/// while the row is disabled, which a grouped form does for the control only.
public struct SettingsRowLabel: View {
    private let title: Text
    private let detail: Text?

    public init(_ title: Text, detail: Text? = nil) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            title
            detail
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .settingsDimsWhenDisabled()
    }
}

#Preview {
    @Previewable @State var isOn = true
    Form {
        Toggle(isOn: $isOn) {
            SettingsRowLabel(Text(verbatim: "Bars move with the music"), detail: Text(verbatim: "Nothing is saved."))
        }
        Toggle(isOn: $isOn) { SettingsRowLabel(Text(verbatim: "Not available")) }
            .disabled(true)
    }
    .formStyle(.grouped)
}
