import CoreAudio
import Foundation
import Testing
@testable import IKonaInfrastructure

@Suite struct AudioProcessTapTests {
    /// With auto-start, `AudioDeviceStart` waits for the tapped app's first sound, so an app that stays
    /// quiet would hold the queue every later tap starts on.
    @Test func startingTheTapDeviceDoesNotWaitForSound() {
        let composition = AudioProcessTap.aggregate(of: UUID())

        #expect(composition[kAudioAggregateDeviceTapAutoStartKey] == nil)
        #expect(composition[kAudioAggregateDeviceIsPrivateKey] as? Bool == true)
    }
}
