import IKonaDomain
import SwiftUI

struct MonitorMetricDetail: View {
    let metric: MonitorMetric
    @State var viewModel: MonitorViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label { Text(metric.title, bundle: .module) } icon: {
                Image(systemName: metric.symbol).foregroundStyle(metric.tint)
            }
            .font(.system(size: 14, weight: .semibold))
            switch metric {
            case .cpu: cpu
            case .memory: memory
            case .storage: storage
            case .battery: battery
            case .network: network
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .font(.system(size: 11, weight: .medium))
    }

    private var reading: MonitorReading? { viewModel.reading }

    private var cpu: some View {
        VStack(alignment: .leading, spacing: 6) {
            summaries {
                summary("Busy", metric.summary(reading))
                summary("User", MonitorValueFormat.percent(reading?.cpu?.user))
                summary("System", MonitorValueFormat.percent(reading?.cpu?.system))
                summary("Idle", MonitorValueFormat.percent(reading?.cpu?.idle))
            }
            history(scale: .percent)
        }
    }

    private var memory: some View {
        let memory = reading?.memory
        return VStack(alignment: .leading, spacing: 6) {
            summaries {
                summary("Estimated used", MonitorValueFormat.bytes(memory?.estimatedUsedBytes))
                summary("Total", MonitorValueFormat.bytes(memory?.totalBytes))
                summary("Wired", MonitorValueFormat.bytes(memory?.wiredBytes))
                summary("Compressed", MonitorValueFormat.bytes(memory?.compressedBytes))
            }
            history(scale: .percent)
        }
    }

    private var storage: some View {
        VStack(alignment: .leading, spacing: 6) {
            summaries {
                summary("Used", MonitorValueFormat.bytes(reading?.storage?.usedBytes))
                summary("Total", MonitorValueFormat.bytes(reading?.storage?.totalBytes))
                summary("Free", MonitorValueFormat.bytes(reading?.storage?.freeBytes))
            }
            MonitorUtilizationBar(fraction: metric.fraction(reading), tint: metric.tint)
            summary("Utilization", metric.summary(reading))
        }
    }

    private var battery: some View {
        VStack(alignment: .leading, spacing: 6) {
            summaries {
                summary("Charge", metric.summary(reading))
                summary("Power source", batterySource)
                summary("Status", batteryStatus)
            }
            MonitorUtilizationBar(fraction: metric.fraction(reading), tint: metric.tint)
        }
    }

    private var network: some View {
        VStack(alignment: .leading, spacing: 6) {
            summaries {
                summary("Download", MonitorValueFormat.rate(reading?.network?.downloadBytesPerSecond),
                        symbol: "line.diagonal")
                summary("Upload", MonitorValueFormat.rate(reading?.network?.uploadBytesPerSecond),
                        symbol: "ellipsis")
            }
            history(scale: .network)
        }
    }

    private var batterySource: String {
        guard let battery = reading?.battery else { return MonitorValueFormat.missing }
        return battery.isOnPowerAdapter ? String(localized: "Power adapter", bundle: .module)
            : String(localized: "Battery", bundle: .module)
    }

    private var batteryStatus: String {
        guard let battery = reading?.battery else { return MonitorValueFormat.missing }
        if battery.isCharging { return String(localized: "Charging", bundle: .module) }
        if battery.isCharged { return String(localized: "Charged", bundle: .module) }
        return String(localized: "Not charging", bundle: .module)
    }

    private func history(scale: MonitorHistoryChart.Scale) -> some View {
        var plots = [MonitorChartPlot(metric: metric, history: viewModel.history)]
        if metric == .network { plots.append(MonitorChartPlot(metric: metric, history: viewModel.history, upload: true)) }
        return MonitorHistoryChart(plots: plots, scale: scale, displaysAxes: true)
    }

    private func summaries<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 16, content: content).fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 5, content: content)
        }
    }

    private func summary(_ label: LocalizedStringKey, _ value: String, symbol: String? = nil) -> some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).accessibilityHidden(true) }
            Text(label, bundle: .module).foregroundStyle(.white.opacity(0.72))
            Text(verbatim: value).monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, bundle: .module))
        .accessibilityValue(Text(verbatim: value))
    }
}

#if DEBUG
#Preview("Monitor detail") {
    let model = MonitorPreview.viewModel()
    MonitorMetricDetail(metric: .network, viewModel: model)
        .frame(width: 420)
        .padding(18)
        .foregroundStyle(.white)
        .background(.black)
        .task { await model.observe() }
}
#endif
