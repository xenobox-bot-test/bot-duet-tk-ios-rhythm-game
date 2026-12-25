import AVFoundation
import XCTest
@testable import RhythmDodge

@MainActor
private final class InterruptionLog {
    var values: [AudioInterruption] = []
}

@MainActor
final class AudioInterruptionTests: XCTestCase {
    func testOnlyLosingADeviceCountsAsARemoval() {
        let key = AVAudioSessionRouteChangeReasonKey
        let removed = AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        let added = AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue
        XCTAssertTrue(AudioInterruption.deviceRemoved.matches([key: removed]))
        XCTAssertFalse(AudioInterruption.deviceRemoved.matches([key: added]))
        XCTAssertFalse(AudioInterruption.deviceRemoved.matches(nil))
    }

    func testOnlyTheStartOfAnInterruptionCounts() {
        let key = AVAudioSessionInterruptionTypeKey
        let began = AVAudioSession.InterruptionType.began.rawValue
        let ended = AVAudioSession.InterruptionType.ended.rawValue
        XCTAssertTrue(AudioInterruption.taken.matches([key: began]))
        XCTAssertFalse(AudioInterruption.taken.matches([key: ended]))
        XCTAssertFalse(AudioInterruption.taken.matches(nil))
    }

    func testTheWatcherReportsUntilItIsStopped() async {
        let watcher = AudioInterruptionWatcher()
        let reported = expectation(description: "reported")
        let log = InterruptionLog()
        watcher.start(for: nil) { interruption in
            log.values.append(interruption)
            reported.fulfill()
        }
        post(.newDeviceAvailable)
        post(.oldDeviceUnavailable)
        await fulfillment(of: [reported], timeout: 5)
        watcher.stop()
        post(.oldDeviceUnavailable)
        await Task.yield()
        XCTAssertEqual(log.values, [.deviceRemoved])
    }

    func testMusicContinuesFromTheSamePlaceInTheLoop() {
        let synthesizer = SongSynthesizer(song: Song.library[0], sampleRate: 22_050)
        let length = synthesizer.loopLength
        let loopDuration = Double(length) / 22_050
        XCTAssertEqual(synthesizer.loopPosition(at: 0), 0)
        XCTAssertEqual(synthesizer.loopPosition(at: -1), 0)
        XCTAssertEqual(synthesizer.loopPosition(at: 1), 22_050 % length)
        XCTAssertEqual(synthesizer.loopPosition(at: loopDuration), 0)
        XCTAssertEqual(synthesizer.loopPosition(at: loopDuration * 3 + 1), 22_050 % length)
    }

    private func post(_ reason: AVAudioSession.RouteChangeReason) {
        NotificationCenter.default.post(
            name: AVAudioSession.routeChangeNotification,
            object: nil,
            userInfo: [AVAudioSessionRouteChangeReasonKey: reason.rawValue]
        )
    }
}
