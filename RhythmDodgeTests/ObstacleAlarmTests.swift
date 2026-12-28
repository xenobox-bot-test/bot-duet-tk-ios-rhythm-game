import XCTest
@testable import RhythmDodge

final class ObstacleAlarmTests: XCTestCase {
    private func makeAlarm(_ notes: [Note]) -> ObstacleAlarm {
        ObstacleAlarm(chart: Chart(notes: notes, approachTime: 1, duration: 10))
    }

    func testMovingIntoADangerousLaneWarnsToo() {
        var alarm = makeAlarm([Note(id: 0, kind: .obstacle, lane: .left, time: 3)])
        XCTAssertFalse(alarm.warns(at: 2.5, in: .right))
        XCTAssertTrue(alarm.warns(at: 2.6, in: .left))
        XCTAssertFalse(alarm.warns(at: 2.7, in: .left))
    }

    func testAPassedObstacleIsForgotten() {
        var alarm = makeAlarm([
            Note(id: 0, kind: .obstacle, lane: .left, time: 3),
            Note(id: 1, kind: .obstacle, lane: .left, time: 5)
        ])
        XCTAssertFalse(alarm.warns(at: 3.5, in: .left))
        XCTAssertTrue(alarm.warns(at: 4.6, in: .left))
    }

    func testNotesNeverWarn() {
        var alarm = makeAlarm([Note(id: 0, kind: .beat, lane: .left, time: 3)])
        XCTAssertFalse(alarm.warns(at: 2.8, in: .left))
    }

    func testTheSettingIsOffAtFirstAndIsRemembered() throws {
        var settings = GameSettings()
        XCTAssertFalse(settings.warnsBySound)
        settings.warnsBySound = true
        let saved = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertTrue(saved.warnsBySound)
        XCTAssertFalse(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).warnsBySound)
    }
}
