import Darwin
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("DarwinMonitorMetricsSource decoding")
struct DarwinMonitorMetricsSourceTests {
    @Test("The CPU decoder maps the four Mach states and widens unsigned ticks")
    func cpuTicks() {
        var stats = host_cpu_load_info_data_t()
        stats.cpu_ticks = (UInt32.max, 20, 30, 40)
        #expect(DarwinMonitorMetricsSource.decodeCPU(stats, status: KERN_SUCCESS, count: 4) ==
            .init(user: 4_294_967_295, system: 20, idle: 30, nice: 40))
    }

    @Test("Failed and short CPU responses are not decoded")
    func invalidCPU() {
        let stats = host_cpu_load_info_data_t()
        #expect(DarwinMonitorMetricsSource.decodeCPU(stats, status: KERN_FAILURE, count: 4) == nil)
        #expect(DarwinMonitorMetricsSource.decodeCPU(stats, status: KERN_SUCCESS, count: 3) == nil)
        #expect(DarwinMonitorMetricsSource.decodeCPU(stats, status: KERN_SUCCESS, count: 5) == nil)
    }

    @Test("Memory works with 16 KiB pages and a VM response with no newer fields")
    func memoryEstimate() {
        var stats = vm_statistics64_data_t()
        stats.internal_page_count = 200
        stats.purgeable_count = 50
        stats.wire_count = 75
        stats.compressor_page_count = 25
        // The fields used end at internal_page_count (byte 144), before the newer counters.
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 36, pageSize: 16_384, totalBytes: 16_384_000
        ) == .init(totalBytes: 16_384_000, estimatedUsedBytes: 4_096_000, wiredBytes: 1_228_800,
                   compressedBytes: 409_600))
    }

    @Test("Invalid estimated usage does not suppress valid wired or compressed readings")
    func memoryUnderflow() {
        var stats = vm_statistics64_data_t()
        stats.internal_page_count = 2
        stats.purgeable_count = 3
        stats.wire_count = 1
        stats.compressor_page_count = 2
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 36, pageSize: 16_384, totalBytes: 163_840
        ) == .init(totalBytes: 163_840, estimatedUsedBytes: nil, wiredBytes: 16_384, compressedBytes: 32_768))
    }

    @Test("An estimate larger than installed memory is omitted, not capped")
    func estimateAboveInstalledMemory() {
        var stats = vm_statistics64_data_t()
        stats.internal_page_count = 11
        stats.wire_count = 1
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 36, pageSize: 16_384, totalBytes: 163_840
        ) == .init(totalBytes: 163_840, estimatedUsedBytes: nil, wiredBytes: 16_384, compressedBytes: 0))
    }

    @Test("An invalid counter conversion cannot fabricate bytes or hide an independent zero")
    func memoryMultiplicationOverflow() {
        var stats = vm_statistics64_data_t()
        stats.wire_count = 2
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 36, pageSize: UInt64.max, totalBytes: UInt64.max
        ) == .init(totalBytes: UInt64.max, estimatedUsedBytes: nil, wiredBytes: nil, compressedBytes: 0))
    }

    @Test("A short VM reply reports fields fully covered by the returned word count", arguments: [
        (count: UInt32(35), wired: UInt64(16_384) as UInt64?, compressed: UInt64(32_768) as UInt64?),
        (count: UInt32(32), wired: UInt64(16_384), compressed: nil),
        (count: UInt32(4), wired: UInt64(16_384), compressed: nil),
        (count: UInt32(3), wired: nil, compressed: nil),
    ])
    func shortMemoryStatistics(fixture: (count: UInt32, wired: UInt64?, compressed: UInt64?)) {
        var stats = vm_statistics64_data_t()
        stats.internal_page_count = 3
        stats.wire_count = 1
        stats.compressor_page_count = 2
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: fixture.count, pageSize: 16_384, totalBytes: 163_840
        ) == .init(totalBytes: 163_840, estimatedUsedBytes: nil,
                   wiredBytes: fixture.wired, compressedBytes: fixture.compressed))
    }

    @Test("Only installed capacity is available when VM statistics or page size cannot be decoded")
    func unavailableMemoryStatistics() {
        let stats = vm_statistics64_data_t()
        let capacity = MonitorMemory(totalBytes: 163_840, estimatedUsedBytes: nil, wiredBytes: nil, compressedBytes: nil)
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_FAILURE, count: 36, pageSize: 16_384, totalBytes: 163_840
        ) == capacity)
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 0, pageSize: 16_384, totalBytes: 163_840
        ) == capacity)
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 36, pageSize: 0, totalBytes: 163_840
        ) == capacity)
        #expect(DarwinMonitorMetricsSource.decodeMemory(
            stats, status: KERN_SUCCESS, count: 36, pageSize: 16_384, totalBytes: 0
        ) == nil)
    }

    @Test("A coherent volume sample reports used bytes and caps free bytes at its total")
    func volume() {
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: 600, free: 200)?.usedBytes == 400)
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: 600, free: 650) == .init(totalBytes: 600, freeBytes: 600))
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: 600, free: 0) == .init(totalBytes: 600, freeBytes: 0))
    }

    @Test("Missing or impossible volume capacity values are not zero readings")
    func invalidVolume() {
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: nil, free: 6) == nil)
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: 600, free: nil) == nil)
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: 600, free: -1) == nil)
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: 0, free: 0) == nil)
        #expect(DarwinMonitorMetricsSource.decodeStorage(total: -1, free: 0) == nil)
    }

    @Test("Network counters preserve 64 bits and select Ethernet and Wi-Fi by index, not a required name")
    func eligibleLinks() {
        let bytes = Fixture.link(index: 7, name: "en0", sent: 4_294_967_321, received: 8_589_934_601)
            + Fixture.otherMessage()
            + Fixture.link(index: 5, name: "eth12", sent: 19, received: 84)
            + Fixture.link(index: 10, name: "wlan0", type: 71, sent: 12, received: 33)
        #expect(bytes.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == [
            "7": MonitorNetworkBytes(sent: 4_294_967_321, received: 8_589_934_601),
            "5": MonitorNetworkBytes(sent: 19, received: 84),
            "10": MonitorNetworkBytes(sent: 12, received: 33),
        ])
    }

    @Test("Cellular deltas contribute to the rate when Ethernet is idle")
    func cellularRate() {
        let ethernet = Fixture.link(index: 7, name: "en0", sent: 500, received: 800)
        let before = ethernet + Fixture.link(index: 8, name: "pdp_ip0", type: IFT_CELLULAR, sent: 200, received: 1_000)
        let after = ethernet + Fixture.link(index: 8, name: "pdp_ip0", type: IFT_CELLULAR, sent: 1_200, received: 4_000)
        let rate = MonitorCounterMath().networkRate(
            from: before.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork),
            to: after.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork), elapsed: .seconds(2)
        )
        #expect(rate == .init(downloadBytesPerSecond: 1_500, uploadBytesPerSecond: 500))
    }

    @Test("PPP traffic is counted only on the underlying Ethernet link", arguments: ["ppp0", "link8"])
    func pppTrafficIsNotDuplicated(name: String) {
        let flags = IFF_UP | IFF_RUNNING | IFF_POINTOPOINT
        let before = Fixture.link(index: 7, name: "en0", sent: 5_000, received: 8_000)
            + Fixture.link(index: 8, name: name, flags: flags, type: IFT_PPP, sent: 200, received: 1_000)
        let after = Fixture.link(index: 7, name: "en0", sent: 7_000, received: 12_000)
            + Fixture.link(index: 8, name: name, flags: flags, type: IFT_PPP, sent: 2_000, received: 4_600)
        let rate = MonitorCounterMath().networkRate(
            from: before.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork),
            to: after.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork), elapsed: .seconds(2)
        )
        #expect(rate == .init(downloadBytesPerSecond: 2_000, uploadBytesPerSecond: 1_000))
    }

    @Test("A physical link with a documented non-Ethernet type needs no Ethernet name")
    func otherPhysicalLink() {
        let bytes = Fixture.link(index: 1, name: "fw0", type: IFT_IEEE1394, sent: 87, received: 110)
        #expect(bytes.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == ["1": .init(sent: 87, received: 110)])
    }

    @Test("Down and loopback links and common virtual duplicates do not contribute to rates")
    func excludedLinks() {
        let bytes = Fixture.link(index: 1, name: "en2", flags: IFF_UP | IFF_LOOPBACK)
            + Fixture.link(index: 2, name: "en3", flags: IFF_RUNNING)
            + Fixture.link(index: 3, name: "bridge0", type: IFT_BRIDGE)
            + Fixture.link(index: 4, name: "utun0", type: IFT_OTHER)
            + Fixture.link(index: 5, name: "awdl0", type: 71)
            + Fixture.link(index: 6, name: "llw0")
            + Fixture.link(index: 7, name: "vmenet0")
            + Fixture.link(index: 8, name: "feth0")
            + Fixture.link(index: 9, name: "en4", type: IFT_L2VLAN)
            + Fixture.link(index: 10, name: "link10", type: IFT_PROPVIRTUAL)
            + Fixture.link(index: 11, name: "link11", type: IFT_GIF)
            + Fixture.link(index: 12, name: "link12", type: IFT_BRIDGE)
            + Fixture.link(index: 13, name: "link13", type: IFT_LOOP)
        #expect(bytes.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == [:])
    }

    @Test("A well-framed interface list with no eligible links is available but empty")
    func noEligibleLinks() {
        let bytes = Fixture.link(index: 1, name: "lo0", flags: IFF_UP | IFF_LOOPBACK, type: IFT_LOOP)
        #expect(bytes.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == [:])
    }

    @Test("A truncated, too short or zero message length invalidates a valid prefix")
    func invalidMessageLengths() {
        let first = Fixture.link(index: 7, name: "en0")
        let second = Fixture.link(index: 8, name: "en1")
        let broken = [Array(second.prefix(3)), Array(second.dropLast()),
                      Fixture.message(length: 0), Fixture.message(length: 3),
                      Fixture.message(length: 4), Fixture.message(length: 160)]
        for tail in broken {
            #expect((first + tail).withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == nil)
        }
    }

    @Test("An unexpected routing version invalidates the full network snapshot")
    func invalidVersion() {
        let first = Fixture.link(index: 7, name: "en0")
        let second = Fixture.link(index: 8, name: "en1", version: UInt8(RTM_VERSION - 1))
        #expect((first + second).withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == nil)
    }

    @Test("An invalid AF_LINK metadata length cannot spill over into the next record")
    func invalidLinkLength() {
        var broken = Fixture.link(index: 7, name: "en0")
        broken[MemoryLayout<if_msghdr2>.size] = 24
        let next = Fixture.link(index: 8, name: "en1")
        #expect((broken + next).withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == nil)

        broken = Fixture.link(index: 7, name: "en0")
        broken[MemoryLayout<if_msghdr2>.size + 5] = 24
        #expect((broken + next).withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == nil)
    }

    @Test("The sole link sockaddr can have word padding but cannot have a trailing payload")
    func linkPadding() {
        // A 19-byte sockaddr is followed by one byte of routing-word padding.
        var padded = Fixture.link(index: 7, name: "en0")
        padded[MemoryLayout<if_msghdr2>.size] = 19
        #expect(padded.withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == ["7": .init(sent: 1, received: 2)])

        var oversized = Fixture.link(index: 8, name: "en1")
        oversized.append(contentsOf: repeatElement(0, count: 64))
        var length = UInt16(oversized.count)
        oversized.replaceSubrange(0..<2, with: withUnsafeBytes(of: &length, Array.init))
        #expect((padded + oversized).withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == nil)
    }

    @Test("Two IFINFO2 records with the same interface index do not define a snapshot")
    func duplicateInterface() {
        let first = Fixture.link(index: 7, name: "en0")
        let second = Fixture.link(index: 7, name: "en0", sent: 311, received: 500)
        #expect((first + second).withUnsafeBytes(DarwinMonitorMetricsSource.decodeNetwork) == nil)
    }
}

private enum Fixture {
    static func link(
        index: UInt16,
        name: String,
        flags: Int32 = IFF_UP | IFF_RUNNING,
        type: Int32 = IFT_ETHER,
        version: UInt8 = UInt8(RTM_VERSION),
        sent: UInt64 = 1,
        received: UInt64 = 2
    ) -> [UInt8] {
        // Use the SDK's C structure to encode the wire record, without the production parser's offsets.
        var link = sockaddr_dl()
        link.sdl_len = UInt8(MemoryLayout<sockaddr_dl>.size)
        link.sdl_family = UInt8(AF_LINK)
        link.sdl_index = index
        link.sdl_type = UInt8(type)
        link.sdl_nlen = UInt8(name.utf8.count)
        // Keep the synthetic address within the fixed sdl_data tail for longer names.
        link.sdl_alen = UInt8(min(6, MemoryLayout.size(ofValue: link.sdl_data) - name.utf8.count))
        withUnsafeMutableBytes(of: &link.sdl_data) { raw in
            for (offset, byte) in name.utf8.enumerated() { raw[offset] = byte }
        }
        var header = if_msghdr2()
        header.ifm_msglen = UInt16(MemoryLayout<if_msghdr2>.size) + UInt16(link.sdl_len)
        header.ifm_version = version
        header.ifm_type = UInt8(RTM_IFINFO2)
        header.ifm_addrs = RTA_IFP
        header.ifm_flags = flags
        header.ifm_index = index
        header.ifm_data.ifi_type = UInt8(type)
        header.ifm_data.ifi_obytes = sent
        header.ifm_data.ifi_ibytes = received
        return withUnsafeBytes(of: &header, Array.init) + withUnsafeBytes(of: &link, Array.init)
    }

    static func message(length: UInt16) -> [UInt8] {
        var length = length
        return withUnsafeBytes(of: &length, Array.init) + [UInt8(RTM_VERSION), UInt8(RTM_IFINFO2)]
    }

    static func otherMessage() -> [UInt8] {
        // Abstract payload, deliberately not decoded; odd length exercises an unaligned next header.
        [5, 0, UInt8(RTM_VERSION), UInt8(RTM_NEWADDR), 0]
    }
}
