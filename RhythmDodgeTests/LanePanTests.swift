import XCTest
@testable import RhythmDodge

@MainActor
final class LanePanTests: XCTestCase {
    private func note(_ lane: Lane, _ kind: Note.Kind = .beat) -> Note {
        Note(id: 0, kind: kind, lane: lane, time: 1)
    }

    func testSoundsStayInTheMiddleUntilTheSettingIsOn() {
        var settings = GameSettings()
        XCTAssertEqual(Lane.allCases.map(settings.pan), [0, 0, 0])
        settings.pansByLane = true
        let pans = Lane.allCases.map(settings.pan)
        XCTAssertEqual(pans, pans.sorted())
        XCTAssertEqual(pans[0], -pans[2])
        XCTAssertEqual(pans[1], 0)
        XCTAssertTrue(pans.allSatisfy { abs($0) <= 1 })
        XCTAssertGreaterThan(pans[2], 0)
    }

    func testTheSettingIsKept() throws {
        var settings = GameSettings()
        settings.pansByLane = true
        let saved = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertTrue(saved.pansByLane)
        XCTAssertFalse(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).pansByLane)
        XCTAssertEqual(SettingsTopic.matching("입체"), [.lanePan])
    }

    func testEveryEventKnowsItsLane() {
        XCTAssertEqual(GameEvent.judged(note(.left), .perfect).lane, .left)
        XCTAssertEqual(GameEvent.judged(note(.right), .miss).lane, .right)
        XCTAssertEqual(GameEvent.obstacleHit(note(.right, .obstacle)).lane, .right)
        XCTAssertEqual(GameEvent.obstacleBlocked(note(.left, .obstacle)).lane, .left)
        XCTAssertEqual(GameEvent.obstacleDodged(note(.left, .obstacle), isClose: true).lane, .left)
        XCTAssertEqual(GameEvent.holdCompleted(note(.right)).lane, .right)
        XCTAssertEqual(GameEvent.holdBroken(note(.left)).lane, .left)
        XCTAssertEqual(GameEvent.feverStarted.lane, .center)
        XCTAssertEqual(GameEvent.finished(cleared: true).lane, .center)
    }

    func testFeedbackPlaysFromBothSides() {
        var settings = GameSettings()
        settings.pansByLane = true
        settings.warnsBySound = true
        settings.usesHaptics = false
        let feedback = LiveFeedback(song: Song.library[0], settings: settings)
        for lane in Lane.allCases {
            feedback.play(.judged(note(lane), .perfect, nil))
            feedback.warn(in: lane)
        }
        feedback.stop()
    }
}
