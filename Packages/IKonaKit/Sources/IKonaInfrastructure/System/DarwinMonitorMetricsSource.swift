import Darwin
import Foundation
import IKonaDomain

/// Reads local counters on a blocking queue; callers own the sampling schedule and baselines.
public nonisolated struct DarwinMonitorMetricsSource: MonitorMetricsSource {
    private static let cpuWordCount = wordCount(of: host_cpu_load_info_data_t.self)
    private static let memoryWordCount = wordCount(of: vm_statistics64_data_t.self)
    private static let routePrefixSize = 4 // UInt16 length, UInt8 version, UInt8 type.
    private static let routeWordSize = MemoryLayout<UInt32>.size
    private static let excludedLinkTypes: Set<Int32> = [
        IFT_LOOP, IFT_BRIDGE, IFT_L2VLAN, IFT_IEEE8023ADLAG, IFT_PROPVIRTUAL, IFT_PROPMUX,
        IFT_EON, IFT_NSIP, IFT_GIF, IFT_FAITH, IFT_STF, IFT_ENC,
        // The link record cannot distinguish direct PPP/PPPoE from PPP carried by a VPN.
        IFT_PPP,
        IFT_PFLOG, IFT_PFSYNC, IFT_CARP, IFT_PKTAP,
    ]
    private static let duplicateLinkPrefixes = [
        "awdl", "llw", "ap", "p2p", "anpi", "XHC", // Auxiliary Apple interfaces.
        "bridge", "bond", "vlan", "feth", "veth", "vmenet", "vmnet", // Virtual/aggregated Ethernet.
        "utun", "tun", "tap", "gif", "stf", "ipsec", "pktap", // Tunnels and packet taps.
    ]

    private let systemCalls = BlockingCallQueue(label: "dev.ngockhanh.iKona.monitor.system")
    private let networkCalls = BlockingCallQueue(label: "dev.ngockhanh.iKona.monitor.network")
    private let storageCalls = BlockingCallQueue(label: "dev.ngockhanh.iKona.monitor.storage")

    public init() {}

    public func readSystemCounters() async -> MonitorCounters {
        await systemCalls.run { Self.systemCounters() } ?? .init(cpu: nil, memory: nil)
    }

    public func readNetworkCounters() async -> [String: MonitorNetworkBytes]? {
        await networkCalls.run { Self.networkCounters() } ?? nil
    }

    public func readStorage() async -> MonitorStorage? {
        await storageCalls.run { Self.storage() } ?? nil
    }

    private static func systemCounters() -> MonitorCounters {
        let totalBytes = ProcessInfo.processInfo.physicalMemory
        let host = mach_host_self()
        guard host != MACH_PORT_NULL else {
            return .init(cpu: nil, memory: decodeMemory(.init(), status: KERN_FAILURE, count: 0,
                                                       pageSize: 0, totalBytes: totalBytes))
        }
        defer { mach_port_deallocate(mach_task_self_, host) }

        var cpuInfo = host_cpu_load_info_data_t()
        var cpuCount = cpuWordCount
        let cpuStatus = withUnsafeMutablePointer(to: &cpuInfo) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(cpuWordCount)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &cpuCount)
            }
        }

        var memoryInfo = vm_statistics64_data_t()
        var memoryCount = memoryWordCount
        let memoryStatus = withUnsafeMutablePointer(to: &memoryInfo) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(memoryWordCount)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &memoryCount)
            }
        }
        var pageSize: vm_size_t = 0
        let pageStatus = host_page_size(host, &pageSize)

        return MonitorCounters(
            cpu: decodeCPU(cpuInfo, status: cpuStatus, count: cpuCount),
            memory: decodeMemory(memoryInfo, status: memoryStatus, count: memoryCount,
                                 pageSize: pageStatus == KERN_SUCCESS ? UInt64(pageSize) : 0, totalBytes: totalBytes)
        )
    }

    private static func wordCount<Value>(of type: Value.Type) -> mach_msg_type_number_t {
        // Mach's in/out counts are numbers of integer_t words, not bytes.
        mach_msg_type_number_t(MemoryLayout<Value>.size / MemoryLayout<integer_t>.size)
    }

    static func decodeCPU(
        _ info: host_cpu_load_info_data_t, status: kern_return_t, count: mach_msg_type_number_t
    ) -> MonitorCPUTicks? {
        guard status == KERN_SUCCESS, count == cpuWordCount else { return nil }
        let (user, system, idle, nice) = info.cpu_ticks // CPU_STATE_USER, SYSTEM, IDLE, NICE.
        return MonitorCPUTicks(user: UInt64(user), system: UInt64(system), idle: UInt64(idle), nice: UInt64(nice))
    }

    static func decodeMemory(
        _ info: vm_statistics64_data_t,
        status: kern_return_t,
        count: mach_msg_type_number_t,
        pageSize: UInt64,
        totalBytes: UInt64
    ) -> MonitorMemory? {
        guard totalBytes > 0 else { return nil }
        guard status == KERN_SUCCESS, count <= memoryWordCount, pageSize > 0 else {
            return .init(totalBytes: totalBytes, estimatedUsedBytes: nil, wiredBytes: nil, compressedBytes: nil)
        }
        let returnedBytes = Int(count) * MemoryLayout<integer_t>.size

        func pages(for field: KeyPath<vm_statistics64_data_t, natural_t>) -> UInt64? {
            guard let offset = MemoryLayout<vm_statistics64_data_t>.offset(of: field),
                  offset + MemoryLayout<natural_t>.size <= returnedBytes else { return nil }
            return UInt64(info[keyPath: field])
        }
        func bytes(for pages: UInt64) -> UInt64? {
            let (bytes, overflow) = pages.multipliedReportingOverflow(by: pageSize)
            return !overflow && bytes <= totalBytes ? bytes : nil
        }

        let wired = pages(for: \.wire_count)
        let compressed = pages(for: \.compressor_page_count)
        var estimate: UInt64?
        if let internalPages = pages(for: \.internal_page_count),
           let purgeable = pages(for: \.purgeable_count), let wired, let compressed {
            let (nonpurgeable, underflow) = internalPages.subtractingReportingOverflow(purgeable)
            let (subtotal, subtotalOverflow) = nonpurgeable.addingReportingOverflow(wired)
            let (estimatedPages, totalOverflow) = subtotal.addingReportingOverflow(compressed)
            if !underflow, !subtotalOverflow, !totalOverflow { estimate = bytes(for: estimatedPages) }
        }
        return MonitorMemory(totalBytes: totalBytes, estimatedUsedBytes: estimate,
                             wiredBytes: wired.flatMap(bytes(for:)), compressedBytes: compressed.flatMap(bytes(for:)))
    }

    private static func storage() -> MonitorStorage? {
        let volume = URL(fileURLWithPath: "/", isDirectory: true)
        let values = try? volume.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey])
        return decodeStorage(total: values?.volumeTotalCapacity, free: values?.volumeAvailableCapacity)
    }

    static func decodeStorage(total: Int?, free: Int?) -> MonitorStorage? {
        guard let total, total > 0, let free, free >= 0 else { return nil }
        return MonitorStorage(totalBytes: UInt64(total), freeBytes: UInt64(free))
    }

    private static func networkCounters() -> [String: MonitorNetworkBytes]? {
        var query = [CTL_NET, PF_ROUTE, 0, AF_LINK, NET_RT_IFLIST2, 0]
        let queryLength = UInt32(query.count)
        var length = 0
        guard sysctl(&query, queryLength, nil, &length, nil, 0) == 0, length > 0 else { return nil }
        let capacity = length
        var data = [UInt8](repeating: 0, count: capacity)
        let status = data.withUnsafeMutableBytes { buffer in
            sysctl(&query, queryLength, buffer.baseAddress, &length, nil, 0)
        }
        // A failed fetch (including ENOMEM on growth) or a size change discards this entire sample.
        guard status == 0, length == capacity else { return nil }
        return data.withUnsafeBytes(decodeNetwork)
    }

    static func decodeNetwork(_ bytes: UnsafeRawBufferPointer) -> [String: MonitorNetworkBytes]? {
        let headerSize = MemoryLayout<if_msghdr2>.size
        var offset = 0
        var seen: Set<UInt16> = []
        var counters: [String: MonitorNetworkBytes] = [:]
        while offset < bytes.count {
            guard bytes.count - offset >= routePrefixSize else { return nil }
            let length = Int(bytes.loadUnaligned(fromByteOffset: offset, as: UInt16.self))
            guard length >= routePrefixSize, length <= bytes.count - offset,
                  bytes[offset + 2] == RTM_VERSION else { return nil }
            let end = offset + length
            defer { offset = end }
            guard bytes[offset + 3] == RTM_IFINFO2 else { continue }
            guard length >= headerSize else { return nil }
            let header = bytes.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
            guard header.ifm_index != 0, seen.insert(header.ifm_index).inserted,
                  header.ifm_addrs == RTA_IFP,
                  let name = interfaceName(in: bytes, from: offset + headerSize, to: end,
                                           index: header.ifm_index) else { return nil }
            guard header.ifm_flags & IFF_UP != 0, header.ifm_flags & IFF_LOOPBACK == 0,
                  isEligibleLink(type: header.ifm_data.ifi_type, name: name) else { continue }
            counters[String(header.ifm_index)] = MonitorNetworkBytes(sent: header.ifm_data.ifi_obytes,
                                                                      received: header.ifm_data.ifi_ibytes)
        }
        return counters
    }

    private static func interfaceName(
        in bytes: UnsafeRawBufferPointer, from start: Int, to end: Int, index: UInt16
    ) -> UnsafeRawBufferPointer.SubSequence? {
        // sockaddr_dl has a fixed prefix and a variable sdl_data tail. The name precedes the address.
        guard let prefix = MemoryLayout<sockaddr_dl>.offset(of: \.sdl_data), end - start >= prefix,
              bytes[start + 1] == AF_LINK,
              bytes.loadUnaligned(fromByteOffset: start + 2, as: UInt16.self) == index else { return nil }
        let length = Int(bytes[start])
        let nameLength = Int(bytes[start + 5])
        let addressLength = Int(bytes[start + 6])
        let selectorLength = Int(bytes[start + 7])
        // RTA_IFP is the only sockaddr. Routing records round sockaddr lengths to 32-bit words.
        let paddedLength = ((length + routeWordSize - 1) / routeWordSize) * routeWordSize
        guard end - start == paddedLength,
              length >= prefix + nameLength + addressLength + selectorLength, nameLength > 0 else { return nil }
        let nameStart = start + prefix
        return bytes[nameStart..<(nameStart + nameLength)]
    }

    private static func isEligibleLink(type: UInt8, name: UnsafeRawBufferPointer.SubSequence) -> Bool {
        // Exclude known duplicate and virtual link types rather than assuming all physical
        // links present as Ethernet or Wi-Fi. Some pseudo-links advertise a physical link type.
        !excludedLinkTypes.contains(Int32(type)) && !duplicateLinkPrefixes.contains { name.starts(with: $0.utf8) }
    }
}
