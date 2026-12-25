import IKonaDomain
import SwiftUI

extension MonitorMetric {
    var title: LocalizedStringKey {
        switch self {
        case .cpu: "CPU"
        case .memory: "Memory"
        case .storage: "Storage"
        case .battery: "Battery"
        case .network: "Network"
        }
    }

    var symbol: String {
        switch self {
        case .cpu: "cpu"
        case .memory: "memorychip"
        case .storage: "internaldrive"
        case .battery: "battery.100percent"
        case .network: "arrow.up.arrow.down"
        }
    }

    var tint: Color {
        switch self {
        case .cpu: Color(red: 64.0 / 255, green: 143.0 / 255, blue: 228.0 / 255)
        case .memory: Color(red: 219.0 / 255, green: 122.0 / 255, blue: 52.0 / 255)
        default: .white.opacity(0.72)
        }
    }

    func fraction(_ reading: MonitorReading?) -> Double? {
        let value: Double? = switch self {
        case .cpu: reading?.cpu?.busy
        case .memory: reading?.memory.flatMap { memory in
            guard memory.totalBytes > 0, let used = memory.estimatedUsedBytes else { return nil }
            return Double(used) / Double(memory.totalBytes)
        }
        case .storage: reading?.storage.flatMap { storage in
            storage.totalBytes > 0 ? Double(storage.usedBytes) / Double(storage.totalBytes) : nil
        }
        case .battery: reading?.battery?.level
        case .network: nil
        }
        return value.flatMap { $0.isFinite ? min(1, max(0, $0)) : nil }
    }

    func summary(_ reading: MonitorReading?) -> String {
        if self == .network {
            guard let network = reading?.network else { return MonitorValueFormat.missing }
            return String(localized: "↓ \(MonitorValueFormat.rate(network.downloadBytesPerSecond)) · ↑ \(MonitorValueFormat.rate(network.uploadBytesPerSecond))", bundle: .module)
        }
        return MonitorValueFormat.percent(fraction(reading))
    }
}

enum MonitorValueFormat {
    static let missing = "—"
    static let bytesPerKibibyte = 1024.0

    static func percent(_ value: Double?) -> String {
        value?.formatted(.percent.precision(.fractionLength(0))) ?? missing
    }

    static func bytes(_ value: UInt64?) -> String {
        guard let value else { return missing }
        return ByteCountFormatter.string(fromByteCount: Int64(clamping: value), countStyle: .file)
    }

    static func rate(_ bytesPerSecond: Double?) -> String {
        guard let bytesPerSecond else { return missing }
        let value = (bytesPerSecond / bytesPerKibibyte).formatted(.number.precision(.fractionLength(0...1)))
        return String(localized: "\(value) KiB/s", bundle: .module)
    }
}
