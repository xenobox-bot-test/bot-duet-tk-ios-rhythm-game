import XCTest
@testable import RhythmDodge

final class ObstacleBoundaryTests: XCTestCase {
    private let block = Note(id: 0, kind: .obstacle, lane: .center, time: 1)
    private let contactStart = 1 - GameEngine.obstacleHalfWidth
    private let contactEnd = 1 + GameEngine.obstacleHalfWidth

    private func engine(_ notes: [Note]) -> GameEngine {
        GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 10))
    }

    func testLeavingJustBeforeContactIsSafe() {
        var game = engine([block])
        XCTAssertEqual(game.tap(.left, at: contactStart - 0.001), [])
        XCTAssertEqual(game.advance(to: 2), [.obstacleDodged(block, isClose: true)])
    }

    func testLeavingExactlyAtContactIsTooLate() {
        var game = engine([block])
        XCTAssertEqual(game.tap(.left, at: contactStart), [.obstacleHit(block)])
        XCTAssertEqual(game.lane, .left)
    }

    func testEnteringJustBeforeTheEndHurts() {
        var game = engine([block])
        _ = game.tap(.left, at: 0.5)
        XCTAssertEqual(game.tap(.center, at: contactEnd - 0.001), [.obstacleHit(block)])
    }

    func testEnteringExactlyAtTheEndIsSafe() {
        var game = engine([block])
        _ = game.tap(.left, at: 0.5)
        XCTAssertEqual(game.tap(.center, at: contactEnd), [.obstacleDodged(block)])
        XCTAssertEqual(game.board.health, ScoreBoard.maximumHealth)
    }

    func testCrossingALaneDuringContactHurtsOnce() {
        var game = engine([block])
        _ = game.tap(.left, at: 0.5)
        XCTAssertEqual(game.tap(.center, at: 1), [.obstacleHit(block)])
        XCTAssertEqual(game.tap(.left, at: 1.01), [])
        XCTAssertEqual(game.tap(.center, at: 1.02), [])
        XCTAssertEqual(game.board.obstacleHits, 1)
    }

    func testOverlappingObstaclesAreJudgedSeparately() {
        let blocks = [
            Note(id: 0, kind: .obstacle, lane: .left, time: 1),
            Note(id: 1, kind: .obstacle, lane: .center, time: 1.05),
            Note(id: 2, kind: .obstacle, lane: .right, time: 1.1)
        ]
        var game = engine(blocks)
        XCTAssertEqual(game.tap(.left, at: 0.9), [])
        XCTAssertEqual(
            game.advance(to: 2),
            [.obstacleHit(blocks[0]), .obstacleDodged(blocks[1], isClose: true), .obstacleDodged(blocks[2])]
        )
    }

    func testObstacleSkippedByALongFrameStillHurts() {
        var game = engine([block])
        _ = game.advance(to: contactStart - 0.01)
        XCTAssertEqual(game.advance(to: contactEnd + 1), [.obstacleHit(block)])
    }

    func testBeatAndObstacleInTheSameLaneAreBothResolved() {
        let beat = Note(id: 1, kind: .beat, lane: .left, time: 1)
        let blocked = Note(id: 2, kind: .obstacle, lane: .left, time: 1)
        var game = engine([beat, blocked])
        XCTAssertEqual(game.tap(.left, at: 1), [.obstacleHit(blocked), .judged(beat, .perfect)])
        XCTAssertEqual(game.board.health, 82)
    }

    func testLastPointOfHealthBlocksTheHit() {
        let blocks = (0..<5).map { Note(id: $0, kind: .obstacle, lane: .center, time: 1 + Double($0)) }
        let beat = Note(id: 9, kind: .beat, lane: .center, time: 5)
        var game = engine(blocks + [beat])
        _ = game.advance(to: 4.5)
        XCTAssertEqual(game.board.health, 20)
        XCTAssertEqual(game.tap(.center, at: 5), [.obstacleHit(blocks[4]), .finished(cleared: false)])
        XCTAssertEqual(game.board.count(of: .perfect), 0)
    }
}
