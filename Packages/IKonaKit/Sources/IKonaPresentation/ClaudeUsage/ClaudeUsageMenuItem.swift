import IKonaDomain
import IKonaApplication
import SwiftUI

/// Show Claude Usage, shown in the menu bar while the feature is on.
public struct ClaudeUsageMenuItem: View {
    @State private var viewModel: ClaudeUsageMenuViewModel

    public init(viewModel: ClaudeUsageMenuViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        if viewModel.isEnabled {
            Button {
                Task { await viewModel.showClaudeUsage() }
            } label: {
                Text("Show Claude Usage", bundle: .module)
            }
            .keyboardShortcut("u", modifiers: [.control, .option, .command], localization: .custom)
        }
    }
}

#if DEBUG

private struct PreviewObserveClaudeUsagePreferencesUseCase: ObserveClaudeUsagePreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveClaudeUsagePreferencesResult {
        let (stream, continuation) = AsyncStream.makeStream(of: ClaudeUsagePreferences.self)
        continuation.yield(ClaudeUsagePreferences(isEnabled: true))
        return ObserveClaudeUsagePreferencesResult(preferences: stream)
    }
}

private struct PreviewShowClaudeUsageUseCase: ShowClaudeUsageUseCase {
    func execute(_ command: Void) async throws {}
}

#Preview {
    let viewModel = ClaudeUsageMenuViewModel(
        observeClaudeUsagePreferencesUseCase: PreviewObserveClaudeUsagePreferencesUseCase(),
        showClaudeUsageUseCase: PreviewShowClaudeUsageUseCase()
    )
    ClaudeUsageMenuItem(viewModel: viewModel)
        .task { await viewModel.observe() }
}
#endif
