import XCTest
@testable import RhythmDodge

@MainActor
final class FeverLeftTests: XCTestCase {
    private func board(feverAt time: TimeInterval) -> ScoreBoard {
        var board = ScoreBoard()
        while board.fevers == 0 {
            board.record(.perfect, offset: 0, at: time)
        }
        return board
    }

    func testTheBarEmptiesAsTheFeverRunsOut() throws {
        let board = self.board(feverAt: 10)
        let full = try XCTUnwrap(FeverLeft(board: board, at: 10))
        XCTAssertEqual(full.ratio, 1)
        XCTAssertEqual(full.seconds, 8)
        let half = try XCTUnwrap(FeverLeft(board: board, at: 14))
        XCTAssertEqual(half.ratio, 0.5, accuracy: 0.001)
        XCTAssertEqual(half.spokenText, "점수 두 배, 4초 남음")
        XCTAssertGreaterThan(try XCTUnwrap(FeverLeft(board: board, at: 17.9)).ratio, 0)
        XCTAssertNil(FeverLeft(board: board, at: 18))
        XCTAssertNil(FeverLeft(board: ScoreBoard(), at: 0))
    }

    func testABoltKeepsTheBarFullForLonger() throws {
        var board = self.board(feverAt: 10)
        board.recordBolt(at: 10)
        let left = try XCTUnwrap(FeverLeft(board: board, at: 10))
        XCTAssertEqual(left.ratio, 1)
        XCTAssertEqual(left.seconds, 10)
    }

    func testTheSessionCountsTheFeverDown() throws {
        let notes = (0..<20).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.5) }
        let session = GameSession(chart: Chart(notes: notes, approachTime: 1, duration: 30), autoPlays: true)
        _ = session.frame(at: 0)
        _ = session.frame(at: 10.2)
        XCTAssertNil(session.feverLeft)
        _ = session.frame(at: 10.6)
        let first = try XCTUnwrap(session.feverLeft)
        _ = session.frame(at: 14.6)
        let later = try XCTUnwrap(session.feverLeft)
        XCTAssertEqual(first.ratio - later.ratio, 0.5, accuracy: 0.001)
        _ = session.frame(at: 18.6)
        XCTAssertNil(session.feverLeft)
    }
}
