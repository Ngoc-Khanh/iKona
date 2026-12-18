import IKonaDomain
import SwiftUI

/// Draws the Debug-only demo activity: a sparkle and a running timer.
public struct DemoIslandContentProvider: IslandContentProvider {
    public init() {}

    public var kind: IslandActivityKind { .demo }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(Image(systemName: "sparkle").foregroundStyle(.white))
    }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(
            Text(activity.startedAt, style: .timer)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.white)
        )
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(
            VStack(alignment: .leading, spacing: 8) {
                Label {
                    Text("Demo activity", bundle: .module)
                } icon: {
                    Image(systemName: "sparkle")
                }
                .font(.headline)
                Text(activity.startedAt, style: .timer)
                    .font(.title2.monospacedDigit())
                Spacer(minLength: 0)
                Button(action: actions.dismiss) {
                    Text("Dismiss", bundle: .module)
                }
            }
            .foregroundStyle(.white)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        )
    }
}
