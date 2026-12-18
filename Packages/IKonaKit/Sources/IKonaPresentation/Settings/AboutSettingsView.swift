import Foundation
import IKonaDomain
import SwiftUI

/// The About pane: version, update check, support, links and credits. Last in the sidebar.
public struct AboutSettingsView: View {
    public static var title: String { String(localized: "About", bundle: .module) }
    public static let icon = SettingsIcon.symbol("info.circle")
    public static let tint = Color.gray

    @State private var viewModel: AboutSettingsViewModel
    @Environment(\.openURL) private var openURL

    public init(viewModel: AboutSettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        SettingsPage(
            title: Self.title, icon: Self.icon, tint: Self.tint,
            summary: Text("Version, updates and information about iKona.", bundle: .module)
        ) {
            versionSection
            updateSection
            supportSection
            linksSection
            creditsSection
        }
    }

    private var versionSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "iKona")
                        .font(.headline)
                    HStack(spacing: 4) {
                        Text(verbatim: viewModel.info.version)
                        if viewModel.info.channel == .beta {
                            HStack(spacing: 0) {
                                Text(verbatim: "(")
                                Text("Beta", bundle: .module)
                                Text(verbatim: ")")
                            }
                        }
                        Text(verbatim: "·")
                        Text("Build \(viewModel.info.build)", bundle: .module)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityElement(children: .combine)
                }
                Spacer()
                Button {
                    Task { await viewModel.copyVersion() }
                } label: {
                    if viewModel.didCopy {
                        Text("Copied", bundle: .module)
                    } else {
                        Text("Copy", bundle: .module)
                    }
                }
            }
        }
    }

    private var updateSection: some View {
        Section {
            LabeledContent {
                updateStatus
            } label: {
                Button {
                    Task { await viewModel.checkForUpdates() }
                } label: {
                    Text("Check for Updates", bundle: .module)
                }
                .disabled(viewModel.updateState == .checking)
            }
        } footer: {
            Text("iKona connects to GitHub only when you check.", bundle: .module)
        }
    }

    @ViewBuilder
    private var updateStatus: some View {
        switch viewModel.updateState {
        case .idle:
            EmptyView()
        case .checking:
            HStack {
                ProgressView()
                    .controlSize(.small)
                Text("Checking…", bundle: .module)
            }
        case .upToDate:
            Label {
                Text("You're on the latest version.", bundle: .module)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        case let .available(version, pageURL, downloadURL):
            VStack(alignment: .trailing, spacing: 6) {
                Text("Version \(version) is available.", bundle: .module)
                HStack {
                    if let downloadURL {
                        Button {
                            openURL(downloadURL)
                        } label: {
                            Text("Download", bundle: .module)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    Button {
                        openURL(pageURL)
                    } label: {
                        Text("What's New", bundle: .module)
                    }
                }
            }
        case let .failed(message):
            Text(message)
                .foregroundStyle(.red)
        }
    }

    private var supportSection: some View {
        Section {
            switch viewModel.info.support {
            case .donate:
                VStack(alignment: .leading, spacing: 8) {
                    Text("iKona is free and open source. If you find it useful, you can buy me a coffee.", bundle: .module)
                    if let url = AboutLinks.koFi {
                        Button {
                            openURL(url)
                        } label: {
                            Label {
                                Text("Support on Ko-fi", bundle: .module)
                            } icon: {
                                Image(systemName: "cup.and.saucer.fill")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            case let .message(text):
                Label {
                    Text(verbatim: text)
                } icon: {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.pink)
                }
            }
        }
    }

    private var linksSection: some View {
        Section {
            linkRow(Text("Source code on GitHub", bundle: .module),
                    symbol: "chevron.left.forwardslash.chevron.right", url: AboutLinks.source)
            linkRow(Text("Changelog", bundle: .module), symbol: "list.bullet.rectangle", url: AboutLinks.changelog)
            linkRow(Text("Report a Bug", bundle: .module), symbol: "ladybug", url: AboutLinks.reportBug)
            linkRow(Text("Install guide", bundle: .module), symbol: "arrow.down.circle",
                    url: AboutLinks.installGuide(languageCode: Bundle.module.preferredLocalizations.first))
        }
    }

    @ViewBuilder
    private func linkRow(_ title: Text, symbol: String, url: URL?) -> some View {
        if let url {
            Button {
                openURL(url)
            } label: {
                HStack {
                    Label { title } icon: { Image(systemName: symbol) }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var creditsSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text("Made by \("Ngoc Khanh")", bundle: .module)
                HStack {
                    if let author = AboutLinks.author {
                        Button {
                            openURL(author)
                        } label: {
                            Text(verbatim: "GitHub")
                        }
                    }
                    if let email = AboutLinks.email {
                        Button {
                            openURL(email)
                        } label: {
                            Text(verbatim: "me@ngockhanh.dev")
                        }
                    }
                }
                .buttonStyle(.link)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Code under the GPL v3 license. The iKona name and icons follow the trademark policy.",
                         bundle: .module)
                    Text("Clawd mascot © Anthropic. iKona is not affiliated with Anthropic.", bundle: .module)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }
}

#if DEBUG
import IKonaApplication

private struct PreviewCheckForUpdates: CheckForUpdatesUseCase {
    let result: CheckForUpdatesResult

    func execute(_ command: CheckForUpdatesCommand) async throws -> CheckForUpdatesResult { result }
}

private struct PreviewCopyText: CopyTextUseCase {
    func execute(_ command: CopyTextCommand) async throws {}
}

#Preview("Free") {
    let result = URL(string: "https://example.com/v1.1.0").map { pageURL in
        CheckForUpdatesResult.available(AppRelease(
            version: AppVersion(major: 1, minor: 1, patch: 0),
            isPrerelease: false,
            pageURL: pageURL,
            downloadURL: URL(string: "https://example.com/iKona-1.1.0.dmg")
        ))
    } ?? .upToDate
    AboutSettingsView(viewModel: AboutSettingsViewModel(
        info: AboutInfo(version: "1.0.0", build: "7", channel: .beta, support: .donate, offersDownload: true),
        checkForUpdatesUseCase: PreviewCheckForUpdates(result: result),
        copyTextUseCase: PreviewCopyText()
    ))
    .frame(width: 530, height: 560)
}

#Preview("Pro") {
    AboutSettingsView(viewModel: AboutSettingsViewModel(
        info: AboutInfo(version: "1.0.0", build: "7", channel: .stable, support: .message("Thank you"), offersDownload: false),
        checkForUpdatesUseCase: PreviewCheckForUpdates(result: .upToDate),
        copyTextUseCase: PreviewCopyText()
    ))
    .frame(width: 530, height: 560)
}
#endif
