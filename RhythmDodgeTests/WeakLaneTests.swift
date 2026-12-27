import XCTest
@testable import RhythmDodge

final class WeakLaneTests: XCTestCase {
    private func board(left: Int = 0, center: Int = 0, right: Int = 0) -> ScoreBoard {
        var board = ScoreBoard()
        for (lane, misses) in [(Lane.left, left), (.center, center), (.right, right)] {
            (0..<misses).forEach { _ in board.record(.miss, in: lane) }
            board.record(.perfect, offset: 0, in: lane)
        }
        return board
    }

    func testTheLaneWithMostOfTheMissesIsNamed() {
        let weak = board(left: 1, right: 4).weakLane
        XCTAssertEqual(weak?.lane, .right)
        XCTAssertEqual(weak?.misses, 4)
        XCTAssertEqual(weak?.lane.title, "오른쪽")
    }

    func testFewOrSpreadMissesNameNothing() {
        XCTAssertNil(board().weakLane)
        XCTAssertNil(board(center: 2).weakLane)
        XCTAssertNil(board(left: 3, center: 3).weakLane)
        XCTAssertNil(board(left: 3, center: 2, right: 2).weakLane)
    }

    func testEachLaneHasItsOwnAccuracy() {
        XCTAssertNil(ScoreBoard().accuracy(in: .left))
        var played = board(left: 1, right: 3)
        XCTAssertEqual(played.accuracy(in: .left), 0.5)
        XCTAssertEqual(played.accuracy(in: .center), 1)
        XCTAssertEqual(played.accuracy(in: .right), 0.25)
        played.record(.good, offset: 0.1, in: .center)
        XCTAssertEqual(played.accuracy(in: .center) ?? 0, 0.8, accuracy: 0.0001)
    }

    func testTheGameRemembersWhereNotesWereMissed() {
        let notes = (0..<4).map { Note(id: $0, kind: .beat, lane: .left, time: 1 + Double($0)) }
        var engine = GameEngine(chart: Chart(notes: notes, approachTime: 1, duration: 6))
        _ = engine.tap(.left, at: 1)
        _ = engine.advance(to: 6)
        XCTAssertEqual(engine.board.timeline.map(\.lane), [.left, .left, .left, .left])
        XCTAssertEqual(engine.board.weakLane?.lane, .left)
        XCTAssertEqual(engine.board.weakLane?.misses, 3)
    }
}
