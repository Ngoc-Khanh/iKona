import Foundation
@testable import IKonaInfrastructure
import IKonaDomain
import Testing

@Suite("PowerSourceDescriptionParser")
struct PowerSourceDescriptionParserTests {
    private let parser = PowerSourceDescriptionParser()

    private func battery(
        capacity: Any = 80,
        maximum: Any = 100,
        state: String = "Battery Power",
        charging: Any = false,
        charged: Any = false,
        toEmpty: Any = 220,
        toFull: Any = -1
    ) -> [String: Any] {
        [
            "Type": "InternalBattery",
            "Current Capacity": capacity,
            "Max Capacity": maximum,
            "Power Source State": state,
            "Is Charging": charging,
            "Is Charged": charged,
            "Time to Empty": toEmpty,
            "Time to Full Charge": toFull,
        ]
    }

    @Test("on battery: level, time to empty and Low Power Mode")
    func onBattery() {
        let status = parser.status(from: [battery()], isLowPowerModeEnabled: true)
        #expect(status == BatteryStatus(
            level: 0.8, isOnPowerAdapter: false, isCharging: false, isCharged: false,
            timeRemaining: .seconds(220 * 60), isLowPowerModeEnabled: true
        ))
    }

    @Test("charging on the adapter: time to full")
    func charging() {
        let status = parser.status(
            from: [battery(state: "AC Power", charging: true, toEmpty: 0, toFull: 45)],
            isLowPowerModeEnabled: false
        )
        #expect(status?.isOnPowerAdapter == true)
        #expect(status?.isCharging == true)
        #expect(status?.timeRemaining == .seconds(45 * 60))
    }

    @Test("charged or not charging on the adapter has no time")
    func chargedOnAdapter() {
        let status = parser.status(
            from: [battery(capacity: 100, state: "AC Power", charged: true, toEmpty: 0, toFull: 0)],
            isLowPowerModeEnabled: false
        )
        #expect(status?.level == 1)
        #expect(status?.isCharged == true)
        #expect(status?.timeRemaining == nil)
    }

    @Test("a time still being calculated is nil")
    func calculating() {
        #expect(parser.status(from: [battery(toEmpty: -1)], isLowPowerModeEnabled: false)?.timeRemaining == nil)
    }

    @Test("reads the bridged values IOKit returns")
    func bridgedValues() {
        let status = parser.status(
            from: [battery(capacity: NSNumber(value: 40), state: "AC Power", charging: NSNumber(value: true), toFull: NSNumber(value: 90))],
            isLowPowerModeEnabled: false
        )
        #expect(status?.level == 0.4)
        #expect(status?.isCharging == true)
        #expect(status?.timeRemaining == .seconds(90 * 60))
    }

    @Test("missing capacity, zero maximum or no internal battery read as nil")
    func missing() {
        var noCapacity = battery()
        noCapacity["Current Capacity"] = nil
        #expect(parser.status(from: [noCapacity], isLowPowerModeEnabled: false) == nil)
        #expect(parser.status(from: [battery(maximum: 0)], isLowPowerModeEnabled: false) == nil)
        #expect(parser.status(from: [["Type": "UPS", "Current Capacity": 50, "Max Capacity": 100]], isLowPowerModeEnabled: false) == nil)
        #expect(parser.status(from: [], isLowPowerModeEnabled: false) == nil)
    }

    @Test("picks the internal battery among other power sources")
    func picksInternalBattery() {
        let ups: [String: Any] = ["Type": "UPS", "Current Capacity": 10, "Max Capacity": 100]
        #expect(parser.status(from: [ups, battery(capacity: 64)], isLowPowerModeEnabled: false)?.level == 0.64)
    }
}
