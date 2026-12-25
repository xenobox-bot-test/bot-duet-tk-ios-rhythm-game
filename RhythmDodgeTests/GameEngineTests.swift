import XCTest
@testable import RhythmDodge

final class GameEngineTests: XCTestCase {
    private func engine(_ notes: [Note], duration: Double = 10) -> GameEngine {
        GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: duration))
    }

    private func beat(_ id: Int, _ lane: Lane, _ time: Double) -> Note {
        Note(id: id, kind: .beat, lane: lane, time: time)
    }

    private func obstacle(_ id: Int, _ lane: Lane, _ time: Double) -> Note {
        Note(id: id, kind: .obstacle, lane: lane, time: time)
    }

    func testTapMovesThePlayerAndHitsTheBeat() {
        let note = beat(0, .left, 1)
        var game = engine([note])
        XCTAssertEqual(game.tap(.left, at: 1), [.judged(note, .perfect)])
        XCTAssertEqual(game.lane, .left)
        XCTAssertEqual(game.board.combo, 1)
    }

    func testUntouchedBeatBecomesAMiss() {
        let note = beat(0, .left, 1)
        var game = engine([note])
        XCTAssertEqual(game.advance(to: 1.1), [])
        XCTAssertEqual(game.advance(to: 1.2), [.judged(note, .miss)])
    }

    func testStayingInTheObstacleLaneHurts() {
        let block = obstacle(0, .center, 1)
        var game = engine([block])
        XCTAssertEqual(game.advance(to: 1), [.obstacleHit(block)])
        XCTAssertEqual(game.board.health, 80)
        XCTAssertEqual(game.advance(to: 2), [])
    }

    func testLeavingBeforeContactDodges() {
        let block = obstacle(0, .center, 1)
        var game = engine([block])
        XCTAssertEqual(game.tap(.right, at: 0.9), [])
        XCTAssertEqual(game.advance(to: 1.2), [.obstacleDodged(block, isClose: true)])
        XCTAssertEqual(game.board.health, 100)
    }

    func testMovingIntoAnActiveObstacleHurts() {
        let block = obstacle(0, .left, 1)
        var game = engine([block])
        XCTAssertEqual(game.tap(.left, at: 1.05), [.obstacleHit(block)])
    }

    func testLongFrameKeepsEventsInTimeOrder() {
        let notes = [beat(0, .left, 1), obstacle(1, .center, 1.05), beat(2, .right, 2)]
        var game = engine(notes)
        XCTAssertEqual(
            game.advance(to: 5),
            [.obstacleHit(notes[1]), .judged(notes[0], .miss), .judged(notes[2], .miss)]
        )
    }

    func testRunningOutOfHealthEndsTheGameOnce() {
        let notes = (0..<8).map { obstacle($0, .center, Double($0) + 1) }
        var game = engine(notes, duration: 20)
        let events = game.advance(to: 20)
        XCTAssertEqual(events.count, 6)
        XCTAssertEqual(events.last, .finished(cleared: false))
        XCTAssertEqual(game.phase, .failed)
        XCTAssertEqual(game.advance(to: 30), [])
        XCTAssertEqual(game.tap(.left, at: 30), [])
    }

    func testClearsAtTheEndOfTheSong() {
        var game = engine([], duration: 3)
        XCTAssertEqual(game.advance(to: 2.9), [])
        XCTAssertEqual(game.advance(to: 3), [.finished(cleared: true)])
        XCTAssertEqual(game.phase, .cleared)
    }

    func testTimeNeverRunsBackwards() {
        var game = engine([beat(0, .left, 1)])
        _ = game.advance(to: 0.9)
        XCTAssertEqual(game.advance(to: 0.5), [])
        XCTAssertEqual(game.time, 0.9)
    }
}
