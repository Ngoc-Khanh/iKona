import SwiftUI

/// The menu bar menu. Activating and quitting the app are closures from the app, so Presentation never
/// touches `NSApplication`.
public struct MenuBarContentView: View {
    @State private var viewModel: MenuBarViewModel
    @Environment(\.openSettings) private var openSettings
    private let extraItems: AnyView
    private let activateApp: () -> Void
    private let quit: () -> Void

    public init(
        viewModel: MenuBarViewModel,
        extraItems: AnyView,
        activateApp: @escaping () -> Void,
        quit: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.extraItems = extraItems
        self.activateApp = activateApp
        self.quit = quit
    }

    public var body: some View {
        #if DEBUG
        Button {
            Task { await viewModel.showDemoActivity() }
        } label: {
            Text("Show Demo Activity", bundle: .module)
        }
        .keyboardShortcut("d")
        Divider()
        #endif
        extraItems
        Divider()
        Button {
            // Open first, then activate: activating while the menu is still closing can leave the
            // window behind other apps.
            openSettings()
            activateApp()
        } label: {
            Text("Settings…", bundle: .module)
        }
        .keyboardShortcut(",")
        Divider()
        if let versionText = viewModel.versionText {
            // A disabled item, as other menu bar apps show their version.
            Text("Version \(versionText)", bundle: .module)
        }
        Button(action: quit) {
            Text("Quit iKona", bundle: .module)
        }
        .keyboardShortcut("q")
    }
}

#if DEBUG
import IKonaApplication

private struct NoOpShowDemoUseCase: ShowDemoIslandActivityUseCase {
    func execute(_ command: Void) async throws {}
}

#Preview {
    MenuBarContentView(
        viewModel: MenuBarViewModel(
            showDemoIslandActivityUseCase: NoOpShowDemoUseCase(),
            appVersion: "1.0.0"
        ),
        extraItems: AnyView(EmptyView()),
        activateApp: {},
        quit: {}
    )
}
#endif
