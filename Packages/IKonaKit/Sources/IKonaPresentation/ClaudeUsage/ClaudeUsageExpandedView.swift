import IKonaDomain
import IKonaApplication
import SwiftUI

/// The expanded Claude Usage: the plan, then one bar per limit with when it resets.
struct ClaudeUsageExpandedView: View {
    @State private var viewModel: ClaudeUsageViewModel
    @State private var mascotClicks = 0

    init(viewModel: ClaudeUsageViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            if viewModel.snapshot.usage?.isCostOnly == true {
                billingDetails
            } else if let limits = viewModel.snapshot.usage?.limits, !limits.isEmpty {
                ForEach(limits) { row($0) }
            } else {
                Text(verbatim: placeholder)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(spacing: 6) {
            if viewModel.snapshot.usage?.isCostOnly == true {
                Text("API billing", bundle: .module)
            } else {
                Text(verbatim: ClaudeUsageFormat.header(plan: viewModel.snapshot.usage?.plan))
            }
            refreshButton
            Spacer(minLength: 0)
            if let staleSince {
                Label {
                    Text(verbatim: staleSince)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(.system(size: 10))
            }
            Button {
                mascotClicks += 1
            } label: {
                ClaudeUsagePlayingMascot(
                    pose: viewModel.pose, set: viewModel.mascot, height: 19,
                    mode: .expanded, clicks: mascotClicks
                )
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Mascot", bundle: .module))
        }
        .font(.system(size: 12))
        .foregroundStyle(.white.opacity(0.6))
        .lineLimit(1)
    }

    private var billingDetails: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Claude Code reports session cost, not 5-hour or weekly limits.", bundle: .module)
                .foregroundStyle(.white.opacity(0.75))
            if let costs = URL(string: "https://platform.claude.com/cost") {
                Link(destination: costs) { Text("View costs", bundle: .module) }
            }
        }
        .font(.system(size: 12))
    }

    /// Reads the limits again; a spinner takes its place while a reading runs.
    private var refreshButton: some View {
        Button {
            Task { await viewModel.refreshNow() }
        } label: {
            ZStack {
                if viewModel.snapshot.isRefreshing {
                    ProgressView().controlSize(.mini)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                }
            }
            .frame(width: 18, height: 18)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.snapshot.isRefreshing)
        .accessibilityLabel(Text("Refresh", bundle: .module))
    }

    private func row(_ limit: ClaudeUsageLimit) -> some View {
        VStack(spacing: 5) {
            HStack(spacing: 8) {
                Text(verbatim: ClaudeUsageFormat.title(limit.window))
                Spacer(minLength: 0)
                Text(verbatim: ClaudeUsageFormat.resetText(limit.resetsAt, now: viewModel.now) ?? "")
                    .foregroundStyle(.white.opacity(0.6))
                Text(verbatim: ClaudeUsageFormat.percentText(limit.used))
                    .foregroundStyle(.white.opacity(0.6))
                    .monospacedDigit()
            }
            .font(.system(size: 12))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            ClaudeUsageBar(used: limit.used)
        }
        .accessibilityElement(children: .combine)
    }

    /// What stands in for the bars before there is anything to draw.
    private var placeholder: String {
        if let error = viewModel.snapshot.error { return ClaudeUsageFormat.message(error) }
        return String(localized: "Reading…", bundle: .module)
    }

    /// When the bars were read, shown only while later readings fail.
    private var staleSince: String? {
        guard viewModel.snapshot.error != nil, let usage = viewModel.snapshot.usage, usage.isCostOnly || !usage.limits.isEmpty else {
            return nil
        }
        return ClaudeUsageFormat.readAtText(usage.readAt)
    }
}

#if DEBUG
#Preview("Expanded — three limits") {
    ClaudeUsageExpandedView(
        viewModel: ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.normal)
    )
    .frame(width: 420, height: 144)
    .background(.black)
}

#Preview("Expanded — API billing") {
    let snapshot = ClaudeUsageSnapshot(usage: ClaudeUsage(report: .costOnly, readAt: .now))
    let viewModel = ClaudeUsagePreviewSupport.viewModel(snapshot)
    ClaudeUsageExpandedView(viewModel: viewModel)
        .frame(width: 420, height: 144)
        .background(.black)
        .task { await viewModel.observe() }
}
#Preview("Expanded — error") {
    ClaudeUsageExpandedView(
        viewModel: ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.notSignedIn)
    )
    .frame(width: 420, height: 144)
    .background(.black)
}

#Preview("Expanded — exhausted") {
    ClaudeUsageExpandedView(
        viewModel: ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.exhausted)
    )
    .frame(width: 420, height: 144)
    .background(.black)
}
#endif
