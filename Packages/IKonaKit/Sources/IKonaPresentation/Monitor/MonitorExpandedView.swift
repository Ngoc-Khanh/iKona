import IKonaDomain
import SwiftUI

struct MonitorExpandedView: View {
    @State var viewModel: MonitorViewModel
    let actions: IslandContentActions
    @FocusState private var focus: Focus?

    private enum Focus: Hashable { case metric(MonitorMetric), back, close }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            ScrollView {
                Group {
                    if let metric = viewModel.selectedMetric {
                        MonitorMetricDetail(metric: metric, viewModel: viewModel)
                    } else {
                        overview
                    }
                }
                .padding(2)
                .id(viewModel.selectedMetric)
            }
            .defaultScrollAnchor(.top)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .foregroundStyle(.white)
        .onChange(of: actions.isPinned, initial: true) { _, _ in updateFocus() }
        .onChange(of: viewModel.selectedMetric) { _, _ in updateFocus() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            if viewModel.selectedMetric != nil {
                Button(action: viewModel.back) {
                    Label { Text("Back", bundle: .module) } icon: { Image(systemName: "chevron.left") }
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.plain)
                .focusable(actions.isPinned)
                .focused($focus, equals: .back)
                .keyboardShortcut(actions.isPinned ? .cancelAction : nil)
            }
            Button(action: actions.pin) {
                HStack(spacing: 5) {
                    Image(systemName: actions.isPinned ? "pin.fill" : "waveform.path")
                        .accessibilityHidden(true)
                    Text("Monitor", bundle: .module)
                    Spacer(minLength: 0)
                }
                .font(.system(size: 13, weight: .semibold))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Keep Monitor open", bundle: .module))
            Button(action: viewModel.close) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusable(actions.isPinned)
            .focused($focus, equals: .close)
            .accessibilityLabel(Text("Close Monitor", bundle: .module))
        }
    }

    private var overview: some View {
        VStack(spacing: 7) {
            HStack(alignment: .top, spacing: 7) {
                metricButton(.cpu, primary: true)
                metricButton(.memory, primary: true)
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 7) { secondaryMetrics }.fixedSize(horizontal: true, vertical: false)
                VStack(spacing: 7) { secondaryMetrics }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var secondaryMetrics: some View {
        ForEach([MonitorMetric.storage, .battery, .network], id: \.self) { metricButton($0, primary: false) }
    }

    private func metricButton(_ metric: MonitorMetric, primary: Bool) -> some View {
        let summary = metric.summary(viewModel.reading)
        return Button { viewModel.select(metric) } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: metric.symbol).foregroundStyle(metric.tint)
                    Text(metric.title, bundle: .module).foregroundStyle(.white.opacity(0.72))
                    Spacer(minLength: 0)
                }
                .font(.system(size: 11, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .center, spacing: 8) {
                    Text(verbatim: summary)
                        .font(.system(size: primary ? 15 : 11, weight: .semibold))
                        .monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                    if metric == .cpu {
                        MonitorHistoryChart(plots: [MonitorChartPlot(metric: .cpu, history: viewModel.history)],
                                            scale: .percent, displaysAxes: false)
                            .frame(maxWidth: 80)
                    } else if metric == .memory {
                        Spacer(minLength: 0)
                        MonitorUtilizationBar(fraction: metric.fraction(viewModel.reading), tint: metric.tint)
                            .frame(maxWidth: 65)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .focusable(actions.isPinned)
        .focused($focus, equals: .metric(metric))
        .accessibilityLabel(Text(metric.title, bundle: .module))
        .accessibilityValue(Text(verbatim: summary))
    }

    private func updateFocus() {
        focus = actions.isPinned ? (viewModel.selectedMetric == nil ? .metric(.cpu) : .back) : nil
    }
}

struct MonitorUtilizationBar: View {
    let fraction: Double?
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(tint.opacity(0.2))
                .overlay(alignment: .leading) {
                    if let fraction, fraction > 0 {
                        Capsule().fill(tint).frame(width: proxy.size.width * fraction)
                    }
                }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Monitor overview") {
    let model = MonitorPreview.viewModel()
    MonitorExpandedView(viewModel: model, actions: .init(dismiss: {}))
        .frame(width: 480, height: 162)
        .background(.black)
        .task { await model.observe() }
}

#Preview("Monitor utilization") {
    MonitorUtilizationBar(fraction: 0.47, tint: MonitorMetric.memory.tint)
        .frame(width: 120)
        .padding(18)
        .background(.black)
}
#endif
