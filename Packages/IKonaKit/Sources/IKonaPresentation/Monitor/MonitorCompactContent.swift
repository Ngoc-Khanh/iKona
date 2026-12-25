import IKonaDomain
import SwiftUI

struct MonitorCompactContent: View {
    @State var viewModel: MonitorViewModel
    let edge: HorizontalEdge
    @Environment(\.islandHasNotch) private var hasNotch

    var body: some View {
        let isLeading = edge == .leading
        let innerEdge: Alignment = isLeading ? .trailing : .leading
        Color.clear.overlay(alignment: innerEdge) {
            HStack(spacing: 5) {
                if isLeading {
                    Image(systemName: "waveform.path").font(.system(size: 14, weight: .semibold))
                    Text("Monitor", bundle: .module)
                } else {
                    Image(systemName: viewModel.reading?.battery?.isCharging == true ? "battery.100percent.bolt" : "battery.100percent")
                        .font(.system(size: 14, weight: .semibold))
                    Text(verbatim: MonitorMetric.battery.summary(viewModel.reading)).monospacedDigit()
                }
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white.opacity(0.85))
            .fixedSize()
            .islandEntranceStep(isLeading ? 0 : 1)
            .padding(isLeading ? .trailing : .leading, hasNotch ? IslandSpacing.notchInset : 0)
            .frame(width: 0, alignment: innerEdge)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLeading ? Text("Monitor", bundle: .module) : Text("Battery", bundle: .module))
        .accessibilityValue(Text(verbatim: isLeading ? usageSummary : MonitorMetric.battery.summary(viewModel.reading)))
    }

    private var usageSummary: String {
        let cpu = MonitorMetric.cpu.summary(viewModel.reading)
        let memory = MonitorMetric.memory.summary(viewModel.reading)
        return String(localized: "CPU: \(cpu), Memory: \(memory)", bundle: .module)
    }
}

struct MonitorCompactAdornments: View {
    @State var viewModel: MonitorViewModel
    @Environment(\.isIslandContentVisible) private var isVisible

    var body: some View {
        IslandDropletChainView(isShown: isVisible) {
            ring(.memory)
        } outerBadge: {
            ring(.cpu)
        }
    }

    private func ring(_ metric: MonitorMetric) -> some View {
        let value = metric.fraction(viewModel.reading)
        let stroke = StrokeStyle(lineWidth: 2.25, lineCap: .round)
        return ZStack {
            Circle().strokeBorder(metric.tint.opacity(0.25), lineWidth: 2.25)
            if let value, value > 0 {
                Circle().trim(from: 0, to: value)
                    .stroke(metric.tint, style: stroke)
                    .padding(1.125)
                    .rotationEffect(.degrees(-90))
            }
            Image(systemName: metric.symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .frame(width: 28, height: 28)
    }
}

#if DEBUG
#Preview("Monitor compact") {
    let model = MonitorPreview.viewModel()
    HStack(spacing: 0) {
        MonitorCompactContent(viewModel: model, edge: .leading)
        Color.clear.frame(width: 220)
        MonitorCompactContent(viewModel: model, edge: .trailing)
    }
    .frame(width: 296, height: 38)
    .padding(.horizontal, 42)
    .environment(\.isIslandContentVisible, true)
    .background(.black)
    .task { await model.observe() }
}

#Preview("Monitor rings") {
    let model = MonitorPreview.viewModel()
    MonitorCompactAdornments(viewModel: model)
        .environment(\.isIslandContentVisible, true)
        .padding(.leading, 130)
        .task { await model.observe() }
}
#endif
