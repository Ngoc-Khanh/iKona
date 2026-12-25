import IKonaDomain
import Testing

@Suite("BatteryNoticeDetector")
struct BatteryNoticeDetectorTests {
    private let defaults = BatteryPreferences.default

    private func status(_ percent: Int, adapter: Bool = false, lowPower: Bool = false) -> BatteryStatus {
        BatteryStatus(
            level: Double(percent) / 100,
            isOnPowerAdapter: adapter,
            isCharging: adapter,
            isLowPowerModeEnabled: lowPower
        )
    }

    private func evaluate(
        _ previous: BatteryStatus?,
        _ current: BatteryStatus,
        preferences: BatteryPreferences = .default,
        latched: Bool = false,
        awaits: Bool = false
    ) -> BatteryNoticeDetector.Outcome {
        BatteryNoticeDetector.evaluate(
            previous: previous,
            current: current,
            preferences: preferences,
            hasPassedThreshold: latched,
            awaitsEstimate: awaits
        )
    }

    @Test("the baseline never shows a notice")
    func baseline() {
        #expect(evaluate(nil, status(50, adapter: true)).notice == nil)
        #expect(evaluate(nil, status(50, lowPower: true)).notice == nil)
        #expect(evaluate(nil, status(10)).notice == nil)
    }

    @Test("a baseline at or under the threshold arms the latch")
    func baselineArmsLatch() {
        #expect(evaluate(nil, status(10)).hasPassedThreshold)
        #expect(!evaluate(nil, status(50)).hasPassedThreshold)
        #expect(!evaluate(nil, status(10, adapter: true)).hasPassedThreshold)
    }

    @Test("plugging in shows the charging notice")
    func plugIn() {
        #expect(evaluate(status(50), status(50, adapter: true)).notice == .charging)
    }

    @Test("changes while already on the adapter or unplugging show nothing")
    func noChargingNotice() {
        #expect(evaluate(status(50, adapter: true), status(51, adapter: true)).notice == nil)
        #expect(evaluate(status(50, adapter: true), status(50)).notice == nil)
    }

    @Test("falling to the threshold warns once per crossing")
    func lowCrossingOnce() {
        let first = evaluate(status(21), status(20))
        #expect(first == BatteryNoticeDetector.Outcome(notice: .lowBattery, hasPassedThreshold: true))
        let second = evaluate(status(20), status(19), latched: first.hasPassedThreshold)
        #expect(second == BatteryNoticeDetector.Outcome(notice: nil, hasPassedThreshold: true))
    }

    @Test("the threshold itself counts as low")
    func thresholdEdge() {
        #expect(evaluate(status(21), status(20)).notice == .lowBattery)
        #expect(evaluate(status(22), status(21)).notice == nil)
    }

    @Test("rising above the threshold re-arms the warning")
    func latchResetsAboveThreshold() {
        let above = evaluate(status(20), status(21), latched: true)
        #expect(above == BatteryNoticeDetector.Outcome(notice: nil, hasPassedThreshold: false))
        #expect(evaluate(status(21), status(20), latched: above.hasPassedThreshold).notice == .lowBattery)
    }

    @Test("the power adapter re-arms the warning, so unplugging under the threshold warns again")
    func latchResetsOnAdapter() {
        let plugged = evaluate(status(15), status(15, adapter: true), latched: true)
        #expect(plugged == BatteryNoticeDetector.Outcome(notice: .charging, hasPassedThreshold: false, awaitsEstimate: true))
        #expect(evaluate(status(15, adapter: true), status(15), latched: plugged.hasPassedThreshold).notice == .lowBattery)
    }

    @Test("Low Power Mode notifies only when it turns on")
    func lowPowerMode() {
        #expect(evaluate(status(50), status(50, lowPower: true)).notice == .lowPowerMode)
        #expect(evaluate(status(50, lowPower: true), status(50)).notice == nil)
        #expect(evaluate(status(50, lowPower: true), status(49, lowPower: true)).notice == nil)
    }

    @Test("low battery wins over Low Power Mode turning on in the same change")
    func lowBatteryFirst() {
        #expect(evaluate(status(21), status(20, lowPower: true)).notice == .lowBattery)
    }

    @Test("a disabled feature or kind never fires, but the latch still follows the level")
    func disabledKinds() {
        var off = defaults
        off.isEnabled = false
        #expect(evaluate(status(50), status(50, adapter: true), preferences: off).notice == nil)
        #expect(evaluate(status(21), status(20), preferences: off) == BatteryNoticeDetector.Outcome(notice: nil, hasPassedThreshold: true))

        var noWarning = defaults
        noWarning.warnsOnLowBattery = false
        #expect(evaluate(status(21), status(20), preferences: noWarning).notice == nil)

        var noLowPower = defaults
        noLowPower.notifiesOnLowPowerMode = false
        #expect(evaluate(status(50), status(50, lowPower: true), preferences: noLowPower).notice == nil)
    }

    @Test("a custom threshold is honoured")
    func customThreshold() {
        var preferences = defaults
        preferences.lowBatteryThreshold = 35
        #expect(evaluate(status(36), status(35), preferences: preferences).notice == .lowBattery)
    }

    @Test("a plug without an estimate waits for one, and reports it once")
    func estimateArrives() {
        let plugged = evaluate(status(50), status(50, adapter: true))
        #expect(plugged.awaitsEstimate)
        var estimated = status(51, adapter: true)
        estimated.timeRemaining = .seconds(3_600)
        let arrived = evaluate(status(50, adapter: true), estimated, awaits: true)
        #expect(arrived.notice == .timeToFull)
        #expect(!arrived.awaitsEstimate)
        #expect(evaluate(estimated, estimated).notice == nil)
    }

    @Test("an estimate already there at the plug needs no second notice")
    func estimateAtPlug() {
        var estimated = status(50, adapter: true)
        estimated.timeRemaining = .seconds(3_600)
        let plugged = evaluate(status(50), estimated)
        #expect(plugged.notice == .charging)
        #expect(!plugged.awaitsEstimate)
    }

    @Test("unplugging or a full battery ends the wait; another notice keeps it")
    func waitEnds() {
        #expect(!evaluate(status(50, adapter: true), status(50), awaits: true).awaitsEstimate)
        var full = status(100, adapter: true)
        full.isCharged = true
        #expect(!evaluate(status(99, adapter: true), full, awaits: true).awaitsEstimate)
        var estimated = status(50, adapter: true, lowPower: true)
        estimated.timeRemaining = .seconds(3_600)
        let lowPower = evaluate(status(50, adapter: true), estimated, awaits: true)
        #expect(lowPower.notice == .lowPowerMode)
        #expect(lowPower.awaitsEstimate)
    }
}
