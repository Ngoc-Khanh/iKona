import IKonaDomain
import SwiftUI

/// The General pane of the Settings window: launch at login and language.
public struct GeneralSettingsView: View {
    public static var title: String { String(localized: "General", bundle: .module) }
    public static let icon = SettingsIcon.symbol("gearshape")
    public static let tint = Color.gray

    @State private var viewModel: GeneralSettingsViewModel

    public init(viewModel: GeneralSettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("Startup and language.", bundle: .module)
        ) {
            Section {
                Toggle(isOn: launchAtLoginBinding) {
                    Text("Launch at login", bundle: .module)
                }
                .disabled(viewModel.isSavingLaunchAtLogin)
                if viewModel.launchAtLogin == .requiresApproval {
                    Text("Approve iKona in System Settings to launch it at login.", bundle: .module)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        Task { await viewModel.openLoginItemsSettings() }
                    } label: {
                        Text("Open Login Items…", bundle: .module)
                    }
                }
            }
            Section {
                Picker(selection: languageBinding) {
                    Text("System", bundle: .module).tag(AppLanguage.system)
                    Text(verbatim: "English").tag(AppLanguage.english)
                    Text(verbatim: "Tiếng Việt").tag(AppLanguage.vietnamese)
                } label: {
                    Text("Language", bundle: .module)
                }
                .disabled(viewModel.isSavingLanguage)
                if viewModel.needsRelaunch {
                    Text("Relaunch iKona to apply the new language.", bundle: .module)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        Task { await viewModel.relaunch() }
                    } label: {
                        Text("Relaunch Now", bundle: .module)
                    }
                    .disabled(viewModel.isRelaunching)
                }
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .disabled(!viewModel.isLoaded)
        .task { await viewModel.load() }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { viewModel.launchAtLogin != .disabled },
            set: { isOn in Task { await viewModel.setLaunchAtLogin(isOn) } }
        )
    }

    private var languageBinding: Binding<AppLanguage> {
        Binding(
            get: { viewModel.language },
            set: { language in Task { await viewModel.selectLanguage(language) } }
        )
    }
}

#if DEBUG
import IKonaApplication

private struct PreviewGetLaunchAtLogin: GetLaunchAtLoginUseCase {
    func execute(_ command: Void) async throws -> GetLaunchAtLoginResult { GetLaunchAtLoginResult(status: .requiresApproval) }
}

private struct PreviewSetLaunchAtLogin: SetLaunchAtLoginUseCase {
    func execute(_ command: SetLaunchAtLoginCommand) async throws -> SetLaunchAtLoginResult {
        SetLaunchAtLoginResult(status: command.isEnabled ? .enabled : .disabled)
    }
}

private struct PreviewOpenLoginItems: OpenLoginItemsSettingsUseCase {
    func execute(_ command: Void) async throws {}
}

private struct PreviewGetLanguage: GetAppLanguageUseCase {
    func execute(_ command: Void) async throws -> GetAppLanguageResult { GetAppLanguageResult(language: .system) }
}

private struct PreviewSetLanguage: SetAppLanguageUseCase {
    func execute(_ command: SetAppLanguageCommand) async throws {}
}

private struct PreviewRelaunch: RelaunchAppUseCase {
    func execute(_ command: Void) async throws {}
}

#Preview {
    GeneralSettingsView(viewModel: GeneralSettingsViewModel(
        getLaunchAtLoginUseCase: PreviewGetLaunchAtLogin(),
        setLaunchAtLoginUseCase: PreviewSetLaunchAtLogin(),
        openLoginItemsSettingsUseCase: PreviewOpenLoginItems(),
        getAppLanguageUseCase: PreviewGetLanguage(),
        setAppLanguageUseCase: PreviewSetLanguage(),
        relaunchAppUseCase: PreviewRelaunch()
    ))
    .frame(width: 530, height: 560)
}
#endif
