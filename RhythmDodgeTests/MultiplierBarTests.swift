import XCTest
@testable import RhythmDodge

final class MultiplierBarTests: XCTestCase {
    private func board(combo: Int) -> ScoreBoard {
        var board = ScoreBoard()
        (0..<combo).forEach { _ in board.record(.perfect) }
        return board
    }

    func testTheBarFillsUpToTheNextMultiplier() {
        for (combo, next, progress) in [(0, 2, 0), (3, 2, 0.3), (9, 2, 0.9), (10, 3, 0), (25, 4, 0.5)] as [(Int, Int, Double)] {
            let board = self.board(combo: combo)
            XCTAssertEqual(board.nextMultiplier, next, "\(combo)")
            XCTAssertEqual(board.multiplierProgress, progress, accuracy: 0.0001, "\(combo)")
        }
    }

    func testTheBarStaysFullAtTheTop() {
        for combo in [30, 34, 70] {
            let board = self.board(combo: combo)
            XCTAssertEqual(board.multiplier, ScoreBoard.maximumMultiplier)
            XCTAssertNil(board.nextMultiplier)
            XCTAssertEqual(board.multiplierProgress, 1)
        }
    }

    func testAMissEmptiesTheBar() {
        var board = self.board(combo: 28)
        board.record(.miss)
        XCTAssertEqual(board.nextMultiplier, 2)
        XCTAssertEqual(board.multiplierProgress, 0)
    }
}
