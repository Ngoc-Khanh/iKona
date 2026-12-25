import SwiftUI

/// The first section of a pane while macOS has not given its feature access it needs: what is missing, what
/// does not work without it, and one button. Leave it out once access is given.
public struct SettingsAccessBanner: View {
    private let title: Text
    private let reason: Text
    private let buttonTitle: Text
    private let action: () async -> Void

    public init(title: Text, reason: Text, buttonTitle: Text? = nil, action: @escaping () async -> Void) {
        self.title = title
        self.reason = reason
        self.buttonTitle = buttonTitle ?? Text("Allow…", bundle: .module)
        self.action = action
    }

    public var body: some View {
        Section {
            HStack(spacing: 11) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    title
                    reason
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 12)
                Button { Task { await action() } } label: { buttonTitle }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

#Preview {
    Form {
        SettingsAccessBanner(
            title: Text(verbatim: "iKona needs Accessibility access"),
            reason: Text(verbatim: "Without it, iKona cannot see the volume keys.")
        ) {}
    }
    .formStyle(.grouped)
}
