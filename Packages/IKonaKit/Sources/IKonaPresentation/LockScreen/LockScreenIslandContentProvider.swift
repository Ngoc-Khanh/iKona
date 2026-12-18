import IKonaDomain
import SwiftUI

/// Registers the lock icon shown on the lock screen with the Island host.
public struct LockScreenIslandContentProvider: IslandContentProvider {
    private let viewModel: LockScreenViewModel

    public init(viewModel: LockScreenViewModel) {
        self.viewModel = viewModel
    }

    public var kind: IslandActivityKind { .lockScreen }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(LockScreenCompactLeading(viewModel: viewModel))
    }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(EmptyView())
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(LockScreenExpandedView(viewModel: viewModel))
    }
}

private struct LockScreenCompactLeading: View {
    @State var viewModel: LockScreenViewModel

    var body: some View {
        LockScreenLockIcon(isLocked: viewModel.isLocked)
    }
}

struct LockScreenExpandedView: View {
    @State private var viewModel: LockScreenViewModel

    init(viewModel: LockScreenViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 10) {
            LockScreenLockIcon(isLocked: viewModel.isLocked, scale: 2)
                .accessibilityHidden(true)
            Group {
                if viewModel.isLocked {
                    Text("Locked", bundle: .module)
                } else {
                    Text("Unlocked", bundle: .module)
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white.opacity(0.8))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
#Preview("Locked") {
    LockScreenExpandedView(viewModel: LockScreenPreviewSupport.viewModel(state: .locked))
        .frame(width: 400, height: 110)
        .background(.black)
}

#Preview("Unlocked") {
    LockScreenExpandedView(viewModel: LockScreenPreviewSupport.viewModel(state: .unlocked))
        .frame(width: 400, height: 110)
        .background(.black)
}
#endif
