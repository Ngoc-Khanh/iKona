import SwiftUI

/// The pane of an announced feature: what it does and that it comes in a later update. Nothing to set.
public struct UpcomingFeatureSettingsView: View {
    private let feature: UpcomingFeature

    public init(feature: UpcomingFeature) {
        self.feature = feature
    }

    public var body: some View {
        SettingsPage(
            title: feature.title, icon: feature.icon, tint: feature.tint, summary: Text(verbatim: feature.summary)
        ) {
            Section {
                Label {
                    Text("Coming in a future update.", bundle: .module)
                } icon: {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

#Preview {
    if let feature = UpcomingFeature.all.first {
        UpcomingFeatureSettingsView(feature: feature)
            .frame(width: 530, height: 560)
    }
}
