import XCTest
@testable import RhythmDodge

@MainActor
final class GamepadPlayTests: XCTestCase {
    private func makeScene(_ notes: [Note]) -> (GameSession, GameScene) {
        let session = GameSession(chart: Chart(notes: notes, approachTime: 1, duration: 6))
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        return (session, scene)
    }

    func testEveryLaneHasTwoButtons() {
        for lane in Lane.allCases {
            XCTAssertEqual(GamepadPlay.allCases.filter { $0.action == .lane(lane) }.count, 2)
        }
        XCTAssertEqual(GamepadPlay.menu.action, .pause)
        XCTAssertEqual(GamepadPlay.buttonY.action, .fever)
    }

    func testAButtonHitsANoteAndMenuPauses() {
        let (session, scene) = makeScene([Note(id: 0, kind: .beat, lane: .right, time: 2)])
        scene.update(101.9)
        scene.press(.buttonB, isDown: true, at: 102)
        scene.press(.buttonB, isDown: false, at: 102.1)
        XCTAssertEqual(session.board.count(of: .perfect), 1)
        XCTAssertEqual(session.lane, .right)
        scene.press(.menu, isDown: true, at: 102.5)
        XCTAssertEqual(session.state.phase, .paused)
    }

    func testAHeldNoteStaysWhileOneOfTwoButtonsIsDown() {
        let (session, scene) = makeScene([Note(id: 0, kind: .beat, lane: .left, time: 2, hold: 1)])
        scene.update(101.9)
        scene.press(.dpadLeft, isDown: true, at: 102)
        scene.press(.buttonX, isDown: true, at: 102.2)
        scene.press(.dpadLeft, isDown: false, at: 102.4)
        XCTAssertTrue(session.isHolding)
        scene.press(.buttonX, isDown: false, at: 102.5)
        XCTAssertFalse(session.isHolding)
        XCTAssertEqual(session.board.brokenHolds, 1)
    }
}
