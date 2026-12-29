import GameController
import XCTest
@testable import RhythmDodge

@MainActor
final class KeyboardPlayTests: XCTestCase {
    private func makeScene(_ notes: [Note]) -> (GameSession, GameScene) {
        let session = GameSession(chart: Chart(notes: notes, approachTime: 1, duration: 6))
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        return (session, scene)
    }

    func testKeysMatchTheLanesFromLeftToRight() {
        let hands: [[GCKeyCode]] = [
            [.keyA, .keyS, .keyD],
            [.keyJ, .keyK, .keyL],
            [.leftArrow, .downArrow, .rightArrow]
        ]
        for keys in hands {
            XCTAssertEqual(
                keys.map { KeyboardPlay.action(for: $0) },
                [.lane(.left), .lane(.center), .lane(.right)]
            )
        }
        XCTAssertEqual(KeyboardPlay.action(for: .spacebar), .pause)
        XCTAssertEqual(KeyboardPlay.action(for: .upArrow), .fever)
        XCTAssertNil(KeyboardPlay.action(for: .keyQ))
    }

    func testAKeyHitsANote() {
        let (session, scene) = makeScene([Note(id: 0, kind: .beat, lane: .left, time: 2)])
        scene.update(101.9)
        scene.key(.keyA, isDown: true, at: 102)
        XCTAssertEqual(session.board.count(of: .perfect), 1)
        XCTAssertEqual(session.lane, .left)
    }

    func testAHeldKeyKeepsALongNote() {
        let (session, scene) = makeScene([Note(id: 0, kind: .beat, lane: .right, time: 2, hold: 1)])
        scene.update(101.9)
        scene.key(.keyD, isDown: true, at: 102)
        scene.update(102.5)
        XCTAssertTrue(session.isHolding)
        scene.key(.keyQ, isDown: false, at: 102.6)
        XCTAssertTrue(session.isHolding)
        scene.update(103.1)
        scene.key(.keyD, isDown: false, at: 103.2)
        XCTAssertEqual(session.board.completedHolds, 1)
    }

    func testTheSpaceBarPausesAndResumes() {
        let (session, scene) = makeScene([Note(id: 0, kind: .beat, lane: .left, time: 5)])
        scene.update(101)
        scene.key(.spacebar, isDown: true, at: 101)
        scene.key(.spacebar, isDown: false, at: 101.1)
        XCTAssertEqual(session.state.phase, .paused)
        scene.key(.spacebar, isDown: true, at: 101.5)
        XCTAssertNotEqual(session.state.phase, .paused)
    }
}
